// Firestore security rules tests for Paws Circle.
// Run from the firebase/ directory: npm test
// (wraps `firebase emulators:exec --only firestore "node --test rules-tests/"`).

import { readFileSync } from "node:fs";
import { after, before, beforeEach, describe, it } from "node:test";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";

const OWNER = "owner-uid";
const HELPER = "helper-uid";
const PENDING = "pending-uid";
const BLOCKED = "blocked-uid";
const STRANGER = "stranger-uid";

const DOG = "dog-1";
const CODE = "K7MRPQ";

let testEnv;

const db = (uid) =>
  uid ? testEnv.authenticatedContext(uid).firestore() : testEnv.unauthenticatedContext().firestore();

/** Seeds one dog with an invite, an owner, an approved helper, a pending
 *  helper, a blocked member, a care period and one offer. */
async function seed() {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const f = ctx.firestore();
    const member = (uid, role, status) => ({
      uid,
      role,
      status,
      relationship: role === "owner" ? "owner" : "owner_friend",
      displayName: uid,
      joinedAt: new Date(),
    });
    await f.doc(`dogs/${DOG}`).set({
      ownerUid: OWNER,
      name: "Biscuit",
      inviteCode: CODE,
      createdAt: new Date(),
    });
    await f.doc(`invites/${CODE}`).set({
      code: CODE,
      dogId: DOG,
      dogName: "Biscuit",
      createdAt: new Date(),
    });
    await f.doc(`dogs/${DOG}/members/${OWNER}`).set(member(OWNER, "owner", "approved"));
    await f.doc(`dogs/${DOG}/members/${HELPER}`).set(member(HELPER, "helper", "approved"));
    await f.doc(`dogs/${DOG}/members/${PENDING}`).set(member(PENDING, "helper", "pending"));
    await f.doc(`dogs/${DOG}/members/${BLOCKED}`).set(member(BLOCKED, "helper", "blocked"));
    await f.doc(`dogs/${DOG}/carePeriods/period-1`).set({
      title: "Trip",
      startDate: new Date("2026-08-10"),
      endDate: new Date("2026-09-05"),
      createdAt: new Date(),
    });
    await f.doc(`dogs/${DOG}/offers/offer-1`).set({
      helperUid: HELPER,
      periodId: "period-1",
      startDate: new Date("2026-08-10"),
      endDate: new Date("2026-08-17"),
      status: "offered",
      createdAt: new Date(),
    });
  });
}

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "paws-circle-test",
    firestore: {
      rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8"),
    },
  });
});

beforeEach(seed);

after(async () => {
  await testEnv.cleanup();
});

// ---------------------------------------------------------------------------

describe("users", () => {
  it("lets a user read and write their own document", async () => {
    await assertSucceeds(db(OWNER).doc(`users/${OWNER}`).set({ name: "Onur", surname: "Cam" }));
    await assertSucceeds(db(OWNER).doc(`users/${OWNER}`).get());
  });

  it("denies reading another user's document", async () => {
    await assertFails(db(HELPER).doc(`users/${OWNER}`).get());
  });

  it("denies writing another user's document", async () => {
    await assertFails(db(HELPER).doc(`users/${OWNER}`).set({ name: "x" }));
  });

  it("denies unauthenticated access", async () => {
    await assertFails(db(null).doc(`users/${OWNER}`).get());
  });
});

describe("invites", () => {
  it("lets any signed-in user get a specific invite", async () => {
    await assertSucceeds(db(STRANGER).doc(`invites/${CODE}`).get());
  });

  it("denies unauthenticated invite reads", async () => {
    await assertFails(db(null).doc(`invites/${CODE}`).get());
  });

  it("denies listing invites", async () => {
    await assertFails(db(STRANGER).collection("invites").get());
  });

  it("denies creating an invite for someone else's dog", async () => {
    await assertFails(
      db(STRANGER).doc("invites/EVIL01").set({ code: "EVIL01", dogId: DOG, dogName: "Biscuit", createdAt: new Date() })
    );
  });

  it("denies updating an existing invite", async () => {
    await assertFails(db(OWNER).doc(`invites/${CODE}`).update({ dogName: "Other" }));
  });
});

describe("dog creation batch", () => {
  it("lets a user create dog + invite + own owner membership atomically", async () => {
    const f = db(STRANGER);
    const batch = f.batch();
    batch.set(f.doc("dogs/new-dog"), {
      ownerUid: STRANGER,
      name: "Rex",
      inviteCode: "NEWDOG",
      createdAt: new Date(),
    });
    batch.set(f.doc("invites/NEWDOG"), {
      code: "NEWDOG",
      dogId: "new-dog",
      dogName: "Rex",
      createdAt: new Date(),
    });
    batch.set(f.doc(`dogs/new-dog/members/${STRANGER}`), {
      uid: STRANGER,
      role: "owner",
      status: "approved",
      relationship: "owner",
      displayName: "Stranger",
      joinedAt: new Date(),
    });
    await assertSucceeds(batch.commit());
  });

  it("denies creating a dog owned by someone else", async () => {
    await assertFails(
      db(STRANGER).doc("dogs/fake-dog").set({ ownerUid: OWNER, name: "Fake", inviteCode: "FAKE01", createdAt: new Date() })
    );
  });
});

describe("dogs", () => {
  it("lets approved and pending members read the dog", async () => {
    await assertSucceeds(db(HELPER).doc(`dogs/${DOG}`).get());
    await assertSucceeds(db(PENDING).doc(`dogs/${DOG}`).get());
  });

  it("denies blocked members and strangers", async () => {
    await assertFails(db(BLOCKED).doc(`dogs/${DOG}`).get());
    await assertFails(db(STRANGER).doc(`dogs/${DOG}`).get());
  });

  it("lets only the owner update or delete the dog", async () => {
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}`).update({ careNotes: "Feed twice a day" }));
    await assertFails(db(HELPER).doc(`dogs/${DOG}`).update({ careNotes: "hijack" }));
    await assertFails(db(HELPER).doc(`dogs/${DOG}`).delete());
  });
});

describe("members: joining", () => {
  const joinDoc = (uid, overrides = {}) => ({
    uid,
    role: "helper",
    status: "pending",
    relationship: "owner_friend",
    displayName: "New Helper",
    inviteCode: CODE,
    joinedAt: new Date(),
    ...overrides,
  });

  it("lets a stranger join as pending with a valid invite code", async () => {
    await assertSucceeds(db(STRANGER).doc(`dogs/${DOG}/members/${STRANGER}`).set(joinDoc(STRANGER)));
  });

  it("denies joining with an invalid code", async () => {
    await assertFails(
      db(STRANGER).doc(`dogs/${DOG}/members/${STRANGER}`).set(joinDoc(STRANGER, { inviteCode: "WRONG1" }))
    );
  });

  it("denies joining with a code that belongs to another dog", async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().doc("invites/OTHER1").set({ code: "OTHER1", dogId: "other-dog", dogName: "Other", createdAt: new Date() });
    });
    await assertFails(
      db(STRANGER).doc(`dogs/${DOG}/members/${STRANGER}`).set(joinDoc(STRANGER, { inviteCode: "OTHER1" }))
    );
  });

  it("denies joining pre-approved", async () => {
    await assertFails(
      db(STRANGER).doc(`dogs/${DOG}/members/${STRANGER}`).set(joinDoc(STRANGER, { status: "approved" }))
    );
  });

  it("denies joining as a fake owner", async () => {
    await assertFails(
      db(STRANGER).doc(`dogs/${DOG}/members/${STRANGER}`).set(joinDoc(STRANGER, { role: "owner", status: "approved" }))
    );
  });

  it("denies creating a membership for someone else", async () => {
    await assertFails(db(STRANGER).doc(`dogs/${DOG}/members/somebody-else`).set(joinDoc("somebody-else")));
  });
});

describe("members: management", () => {
  it("lets the owner approve and block members", async () => {
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/members/${PENDING}`).update({ status: "approved" }));
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/members/${HELPER}`).update({ status: "blocked" }));
  });

  it("denies helpers changing their own status or role", async () => {
    await assertFails(db(PENDING).doc(`dogs/${DOG}/members/${PENDING}`).update({ status: "approved" }));
    await assertFails(db(HELPER).doc(`dogs/${DOG}/members/${HELPER}`).update({ role: "owner" }));
  });

  it("lets a member update their own profile fields", async () => {
    await assertSucceeds(db(HELPER).doc(`dogs/${DOG}/members/${HELPER}`).update({ displayName: "Ayla D." }));
  });

  it("denies a helper changing another member's status", async () => {
    await assertFails(db(HELPER).doc(`dogs/${DOG}/members/${PENDING}`).update({ status: "approved" }));
  });

  it("lets a member leave (delete own doc), and the owner remove members", async () => {
    await assertSucceeds(db(HELPER).doc(`dogs/${DOG}/members/${HELPER}`).delete());
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/members/${PENDING}`).delete());
  });

  it("lets a blocked member still delete their own membership", async () => {
    await assertSucceeds(db(BLOCKED).doc(`dogs/${DOG}/members/${BLOCKED}`).delete());
  });

  it("lets members read the circle, denies strangers", async () => {
    await assertSucceeds(db(HELPER).collection(`dogs/${DOG}/members`).get());
    await assertFails(db(STRANGER).collection(`dogs/${DOG}/members`).get());
  });

  it("lets a user read their own membership even before approval", async () => {
    await assertSucceeds(db(PENDING).doc(`dogs/${DOG}/members/${PENDING}`).get());
  });
});

describe("members: collection-group query (home screen)", () => {
  it("lets a user query their own memberships across dogs", async () => {
    await assertSucceeds(db(HELPER).collectionGroup("members").where("uid", "==", HELPER).get());
  });

  it("denies querying someone else's memberships", async () => {
    await assertFails(db(STRANGER).collectionGroup("members").where("uid", "==", HELPER).get());
  });

  it("denies an unfiltered collection-group query", async () => {
    await assertFails(db(HELPER).collectionGroup("members").get());
  });
});

describe("care periods", () => {
  const period = { title: "Weekend", startDate: new Date("2026-10-01"), endDate: new Date("2026-10-04"), createdAt: new Date() };

  it("lets the owner create, update and delete periods", async () => {
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/carePeriods/p2`).set(period));
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/carePeriods/p2`).update({ title: "Long weekend" }));
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/carePeriods/p2`).delete());
  });

  it("denies helpers writing periods", async () => {
    await assertFails(db(HELPER).doc(`dogs/${DOG}/carePeriods/p3`).set(period));
  });

  it("lets members read periods, denies strangers and blocked", async () => {
    await assertSucceeds(db(PENDING).collection(`dogs/${DOG}/carePeriods`).get());
    await assertFails(db(STRANGER).collection(`dogs/${DOG}/carePeriods`).get());
    await assertFails(db(BLOCKED).collection(`dogs/${DOG}/carePeriods`).get());
  });
});

describe("offers", () => {
  const offer = (uid, status = "offered") => ({
    helperUid: uid,
    periodId: "period-1",
    startDate: new Date("2026-08-18"),
    endDate: new Date("2026-08-25"),
    status,
    createdAt: new Date(),
  });

  it("lets an approved helper create their own offer", async () => {
    await assertSucceeds(db(HELPER).doc(`dogs/${DOG}/offers/new-offer`).set(offer(HELPER)));
  });

  it("lets a pending helper create an offer too", async () => {
    await assertSucceeds(db(PENDING).doc(`dogs/${DOG}/offers/pending-offer`).set(offer(PENDING)));
  });

  it("denies creating an offer that is already confirmed", async () => {
    await assertFails(db(HELPER).doc(`dogs/${DOG}/offers/sneaky`).set(offer(HELPER, "confirmed")));
  });

  it("denies creating an offer on someone else's behalf", async () => {
    await assertFails(db(HELPER).doc(`dogs/${DOG}/offers/spoof`).set(offer(PENDING)));
  });

  it("lets the owner confirm and decline offers", async () => {
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/offers/offer-1`).update({ status: "confirmed" }));
    await assertSucceeds(db(OWNER).doc(`dogs/${DOG}/offers/offer-1`).update({ status: "declined" }));
  });

  it("denies a helper confirming their own offer", async () => {
    await assertFails(db(HELPER).doc(`dogs/${DOG}/offers/offer-1`).update({ status: "confirmed" }));
  });

  it("lets a helper tweak their own offer's dates while unconfirmed", async () => {
    await assertSucceeds(
      db(HELPER).doc(`dogs/${DOG}/offers/offer-1`).update({ endDate: new Date("2026-08-19") })
    );
  });

  it("denies a helper editing a confirmed offer", async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().doc(`dogs/${DOG}/offers/offer-1`).update({ status: "confirmed" });
    });
    await assertFails(
      db(HELPER).doc(`dogs/${DOG}/offers/offer-1`).update({ endDate: new Date("2026-08-30") })
    );
  });

  it("lets a helper withdraw (delete) their own offer", async () => {
    await assertSucceeds(db(HELPER).doc(`dogs/${DOG}/offers/offer-1`).delete());
  });

  it("denies a helper deleting someone else's offer", async () => {
    await assertFails(db(PENDING).doc(`dogs/${DOG}/offers/offer-1`).delete());
  });

  it("lets members read offers, denies blocked members", async () => {
    await assertSucceeds(db(PENDING).collection(`dogs/${DOG}/offers`).get());
    await assertFails(db(BLOCKED).collection(`dogs/${DOG}/offers`).get());
  });
});

describe("reports", () => {
  it("lets a signed-in user file a report as themselves", async () => {
    await assertSucceeds(
      db(HELPER).doc("reports/r1").set({
        dogId: DOG,
        reporterUid: HELPER,
        reportedUid: PENDING,
        reason: "Suspicious behaviour",
        createdAt: new Date(),
      })
    );
  });

  it("denies reporting under someone else's identity", async () => {
    await assertFails(
      db(HELPER).doc("reports/r2").set({
        dogId: DOG,
        reporterUid: OWNER,
        reportedUid: PENDING,
        reason: "spoofed",
        createdAt: new Date(),
      })
    );
  });

  it("denies reading reports from clients", async () => {
    await assertFails(db(OWNER).collection("reports").get());
  });
});

describe("account deletion cleanup", () => {
  it("lets a helper delete their offers and membership", async () => {
    const f = db(HELPER);
    await assertSucceeds(f.doc(`dogs/${DOG}/offers/offer-1`).delete());
    await assertSucceeds(f.doc(`dogs/${DOG}/members/${HELPER}`).delete());
  });

  it("lets the owner cascade-delete the whole dog", async () => {
    const f = db(OWNER);
    const batch = f.batch();
    for (const uid of [OWNER, HELPER, PENDING, BLOCKED]) {
      batch.delete(f.doc(`dogs/${DOG}/members/${uid}`));
    }
    batch.delete(f.doc(`dogs/${DOG}/carePeriods/period-1`));
    batch.delete(f.doc(`dogs/${DOG}/offers/offer-1`));
    batch.delete(f.doc(`invites/${CODE}`));
    batch.delete(f.doc(`dogs/${DOG}`));
    await assertSucceeds(batch.commit());
  });
});
