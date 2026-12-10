# code-search-bench-subset

A small public sample from **code-search-bench**, a benchmark that tests whether a coding agent can find the root cause of a real bug in a large codebase.

## How a task works

- The agent gets a checkout of a real open-source repo at the commit **just before** an upstream bug fix was merged. The fixes were merged after current models' training cutoffs.
- The prompt describes the bug the way a user would report it, with symptoms only. It does not mention file or function names.
- The agent searches the code (read, grep, shell; no internet access beyond the model API) and writes the name of the responsible function to `/app/answer.txt`.
- The grader checks for an exact match with the function the upstream fix changed. A qualified name such as `file.rs:name` or `Type::name` counts the same as the bare name. The score for each trial is 1 or 0.

## What's in this subset

Two Ladybird (LibWeb, Rust) tasks where **Claude Opus 5.5 and Claude Fable 5.2 both scored 0/3**, while other models solved them:

| Task | Upstream fix | Expected answer | Opus 5.5 / Fable 5.2 answer (every trial) |
|---|---|---|---|
| [`cell-in-fixed-width-inline-block-overflows`](tasks/cell-in-fixed-width-inline-block-overflows) | [ladybird#15731](https://github.com/LadybirdBrowser/ladybird/pull/15731) | `generate_missing_parents` | `compute_table_box_inline_size_inside_wrapper` |
| [`flex-button-aspect-ratio-before-crash`](tasks/flex-button-aspect-ratio-before-crash) | [ladybird#14490](https://github.com/LadybirdBrowser/ladybird/pull/14490) | `ancestor_facts_from_parent` | `anonymous_button_content_box` |

On these same two tasks, other models scored: Gemini 4 Neon 6/6, Claude Sonnet 5.5 5/6, and GPT-6.2 Astra 5/6.

## Layout

```
tasks/<task>/
  instruction.md          # the prompt the agent sees
  task.toml               # metadata: repo, commit, upstream PR/issue, expected answer, resource limits
  environment/Dockerfile  # sandbox with the repo checked out at the pre-fix commit
  solution/solve.sh       # reference solution
  tests/test.sh, grade.py # grader, which writes 1 or 0 to the reward file

trajectories/
  manifest.csv            # one row per trial: model, answer, correct, minutes, cost
  <task>/<model>/trial-N__<id>/
    session.jsonl         # full agent transcript
    answer.txt            # what the agent submitted
    result.json, config.json, trial.log
    verifier/             # reward.txt and grader output
```

All 12 trajectories (2 tasks × 2 models × 3 trials) are failures, with reward 0.
