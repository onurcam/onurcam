# CLAUDE.md — AI Assistant Guide for onurcam/onurcam

This file provides context and conventions for AI assistants (Claude Code and others) working in this repository.

## Repository Overview

This is a **personal portfolio and GitHub profile repository** for Onur Çam — an entrepreneurial engineer with 19 years of experience in e-commerce, full-stack development, and AI/ML applications.

The repository contains a single primary file:

| File        | Purpose                                              |
|-------------|------------------------------------------------------|
| `README.md` | GitHub profile page shown on github.com/onurcam     |

There is no source code, build system, or test infrastructure in this repository.

## Repository Structure

```
onurcam/
├── README.md      # GitHub profile README (portfolio/bio)
└── CLAUDE.md      # This file — AI assistant guide
```

## Content and Purpose

### README.md
The `README.md` serves as Onur's public GitHub profile page. It covers:
- Professional introduction and background
- Core strengths (Business/Entrepreneurship, E-commerce, Full-Stack, AI/ML)
- Latest project: [Haberler](https://www.haberler.com.au) — a Turkish news platform for the Australian community
- Contact links (LinkedIn, personal website)

**Technologies mentioned in the profile:**
- Backend: PHP, SQL, Odoo
- Frontend/Mobile: HTML, Swift, Kotlin
- E-commerce: Shopify, Shopify Plus, Omnisend
- AI/ML: customer segmentation, product description generation, chatbots

## Development Workflow

### Branching
- Default branch: `main` (remote) / `master` (local legacy)
- Feature/AI branches follow the pattern: `claude/<description>-<session-id>`

### Making Changes
Since this is a documentation-only repository, all meaningful changes are edits to `README.md` or `CLAUDE.md`.

```bash
# Edit content
# Then commit and push
git add README.md
git commit -m "Update README: <what changed and why>"
git push -u origin <branch-name>
```

### Commit Message Conventions
- Keep messages concise and descriptive
- Use the imperative mood: "Add", "Update", "Fix", "Remove"
- Example: `Update README: add new project section`

## Conventions for AI Assistants

### What to do
- **Preserve the professional tone** — the README is a public-facing document representing Onur's brand
- **Keep content accurate** — only update facts, projects, or skills that Onur explicitly requests
- **Maintain markdown formatting** — use headers, bullet lists, bold text consistently with the existing style
- **Commit and push** changes to the designated feature branch after making edits

### What NOT to do
- Do not invent or fabricate professional details, metrics, or project names
- Do not add or remove sections without explicit instruction
- Do not introduce source code, scripts, or build tooling unless requested
- Do not push directly to `main`/`master` — always use a feature branch

## Contact & Links

- **LinkedIn:** https://www.linkedin.com/in/onurcam/
- **Personal Website:** https://www.haberler.com.au
