# `_template` — starting a new grove project

Copy this directory to a new project name and edit in place:

```sh
cp -r _template my-project
cd my-project
```

The placeholder `project.eu` / `tests.eu` render and pass `eu test` as-is, so the
template is always a known-good starting point:

```sh
eu test tests.eu     # => RESULT: PASS
```

Then make the project conform to the
[acceptance criteria](../CONTRIBUTING.md#acceptance-criteria):

1. Replace `project.eu` with your model and renderers, and rename it to `<project>.eu`.
2. Update the `import` in `tests.eu` to match the new filename.
3. Replace the placeholder with real `test-*` targets, including at least one
   **integrity / invariant** check.
4. Add at least one worked example under `examples/`.
5. Write a `README.md` covering the corpus, the pain, the eucalypt approach, how to run
   it, and its targets.

Run `eu fmt --write *.eu` before committing.
