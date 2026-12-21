# AI Skills Stack

A collection of portable [Agent Skills](https://agentskills.io/specification). Each skill lives in `skills/<name>/` with a `SKILL.md` entry point and any supporting references or examples.

## Skills

- [Technical PDF generation](skills/technical-pdf-generation/SKILL.md) — create or revise print-ready technical tutorials, textbooks, engineering guides, and reports. Includes a general authoring workflow, an optional digital-design visualization profile, and a non-hardware Typst example.

## Use a skill

Install with the [Skills CLI](https://github.com/vercel-labs/skills):

```sh
npx skills add jlo-altera/ai-skills-stack --skill technical-pdf-generation
```

Or copy the entire `skills/technical-pdf-generation` directory to your agent's skill directory so its relative references stay intact. If your agent does not discover skills automatically, point it to `skills/technical-pdf-generation/SKILL.md`.

Try: “Create a two-page, print-friendly PDF for beginners that explains a data pipeline bottleneck using a worked example and an original diagram.” For hardware topics, ask for the digital-design visualization profile when schematic or timing conventions apply.

## Verify the example

With PowerShell, Typst (tested with 0.14.2), and Poppler (`pdfinfo`, `pdftotext`, and `pdftoppm`) on `PATH`, run:

```sh
pwsh -NoProfile -File tests/Test-TechnicalPdfSkill.ps1
```

The check verifies discovery metadata and relative links, then compiles the bundled example and checks its page size, extractable text, and color and grayscale rendering. It leaves no build artifacts in the checkout. See the [production reference](skills/technical-pdf-generation/references/production.md) for a manual print review and commands to keep the PDF and previews.
