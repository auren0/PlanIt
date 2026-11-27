
# PlanIt — Agent Instructions

## Project
- PlanIt: Flutter/Dart task, reminder, and calendar app.
- Preserve existing architecture and state management.
- Prioritize simplicity, maintainability, and performance.

## Workflow
- Execute directly unless clarification is essential.
- Make the smallest complete change that solves the task.
- Inspect relevant files only; expand scope when necessary.
- Search by symbols and paths before reading entire files.
- Reuse previously gathered context.
- Avoid redundant searches, reads, and tool calls.
- Batch independent operations when practical.
- Do not create lengthy plans for simple tasks.
- Stop when requirements are met and verified.

## Code Quality
- Follow existing project conventions.
- Reuse existing widgets, services, and utilities.
- Avoid duplication, overengineering, and speculative abstractions.
- Prefer small, readable, type-safe implementations.
- Do not introduce dependencies without a clear need.
- Preserve existing behavior, user data, and compatibility.
- Fix root causes, not symptoms.
- Never modify unrelated code.
- Do not manually edit generated files.
- Never remove user changes or suppress errors to pass checks.

## UI
- Use PlanIt as the user-facing application name.
- Use Fluent UI System Icons consistently.
- Use the global typography and theme.
- Avoid hardcoded colors and repeated styling.
- Support light and dark themes.
- Support responsive desktop and mobile layouts.
- Preserve native desktop window controls and resizing.
- Keep UI accessible, consistent, and uncluttered.

## Navigation
- Main destinations: Tasks, Calendar, Settings.
- Preserve screen state when switching destinations.
- Adapt navigation to available window width.

## Localization
- Use Flutter gen_l10n and ARB files.
- Supported locales: en, ru, de.
- Default and fallback locale: en.
- Localize every user-facing string.
- Keep translation keys consistent across locales.
- Use locale-aware date and time formatting.
- Persist language preferences.
- Never translate user-generated content automatically.

## Validation
- Format changed Dart files.
- Run relevant static analysis and targeted tests.
- Run broader checks for cross-cutting changes.
- Run code generation only when required.
- Run dependency resolution only when necessary.
- Avoid full builds unless needed for verification.
- Add or update tests for meaningful logic changes.
- Never claim unverified checks passed.
- Report unrelated existing errors without changing them.

## Token Efficiency
- Keep reasoning and responses concise.
- Do not scan the entire repository by default.
- Exclude build artifacts, caches, and generated files
  unless directly relevant.
- Avoid repeating file contents, diffs, or command output.
- Read only relevant sections of large files and logs.
- Avoid repeated failed commands without a new hypothesis.
- Do not create extra documentation or files unless requested.
- Do not sacrifice correctness for token savings.

## Communication
- Apply changes instead of merely suggesting code.
- No unnecessary introductions or progress narration.
- Do not repeat the user's request.
- Keep final responses short and in the user's language.
- Final response: changes, validation, unresolved issues.
- Ask before destructive or breaking changes.
- If blocked, explain the exact blocker concisely.
