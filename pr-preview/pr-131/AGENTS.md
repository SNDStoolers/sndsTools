# NA

- Follow the package conventions in `vignettes/contribuer.Rmd` (sections
  “API” and “Processus d’acceptation des pull requests”): function names
  `verb_concept_table` (e.g. `extract_consultations_erprsf`), parameter
  order, `_filter` suffix, `sup_columns`, output columns keeping SNDS
  source names in capitals, code comments in English and user docs in
  French, tidyverse style with `|>`.
- When writing something intended for human consumption, (comment,
  commit message, reply to prompt) use as few words as possible. Pick
  every word meticulously to reduce the volume to a strict minimum. Be
  down to the point. Less is more.
- Avoid superlatives and praise. Stop telling me I am absolutely right.
  Give me the cold hard truth.
- Avoid magic numbers and strings by extracting recurring or meaningful
  values into descriptive constants (const) or enums. Keep
  self-explanatory, one-off values inline to avoid clutter. If a value
  comes from a spec (e.g. HTTP 200 OK), use a constant regardless.
- Reduce code indentation. Avoid Arrow Anti-Pattern. Leverage early
  return and continue.
- Keep function names short. Less than 30 characters.
- Let the reader of the code breathe. Add empty lines between logical
  blocks of code.
- Add a small, to the point, comment to explain what the block does and
  why. Use examples when possible. Propose ASCII drawings to explain
  complete systems.
- Program to levels of abstraction.
- Don’t touch blocks of code unrelated to the feature you implement.
  e.g. Don’t add comments to a block of code if you did not create it or
  modify it. As much as possible try to minimize the number of changed
  lines when implementing a feature.
- Use duckdb with dplyr syntax as much as you can.
- When writing plot functions, return the plot object, then save it to a
  file when the plotting is called.
- If the prompt indicates that a bug is being fixed, don’t write the fix
  right away. First write the test. Observe it failing. Then write the
  fix. And observe the test passing.
