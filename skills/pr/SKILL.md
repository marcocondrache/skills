---
name: pr
description: "Use when opening, editing, or stacking a pull request or writing a commit message, as in 'open a PR', 'write the PR description', 'stack these PRs', 'rebase the stack', or /pr. Sets the commit, title, and body conventions and opens the PR."
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/context.sh) Bash(git status *) Bash(git log *) Bash(git diff *) Bash(git show *) Bash(gh pr view *) Bash(gh pr list *) mcp__t3-code__pull_request_read mcp__t3-code__pull_request_list
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          if: Bash(gh pr create *)
          command: perl "${CLAUDE_PLUGIN_ROOT}/skills/pr/scripts/check-pr.pl"
        - type: command
          if: Bash(gh pr edit *)
          command: perl "${CLAUDE_PLUGIN_ROOT}/skills/pr/scripts/check-pr.pl"
    - matcher: "^mcp__.+__(pull_request_(create|update)|(create|update)_pull_request)$"
      hooks:
        - type: command
          command: perl "${CLAUDE_PLUGIN_ROOT}/skills/pr/scripts/check-pr.pl"
---

# PR

## Current state

!`${CLAUDE_SKILL_DIR}/scripts/context.sh`

When the repo lists a contributing guide or PR template above, read it. Its conventions win over this skill. The recent titles on the base branch show the convention in practice.

## Which tool to use

Some hosts ship their own pull request tools. T3 Code has `mcp__t3-code__pull_request_create`, `pull_request_update`, `pull_request_read`, and `pull_request_merge`, and they tie the PR to the thread, which `gh` does not. When the session has tools like these, use them to create, edit, view, and merge. They may be deferred, so look for them with `ToolSearch` before you decide they are absent.

Use `gh` when the session has no such tools, or for a step they cannot do. If you open a PR with `gh` on a host that links PRs, link it yourself.

## Before opening

Read the full diff with `git diff <base>...HEAD`. Delete comments that narrate what the code does and keep only a comment that explains a non-obvious why. Apply the `unslop` skill to any prose the diff adds.

Rebase into small, ordered commits. Each commit lands on its own and the order tells the story. Amend when a fix belongs in the commit just made, and add a new commit when the fix is separable. After you rewrite a branch that is already pushed, push it with `git push --force-with-lease`, never `--force`.

## Size and stacks

Prefer several narrow PRs to one large PR. A stack is a chain of base branches. The root PR targets the default branch. Each child branch rebases onto its parent's exact tip and its PR targets the parent branch. Set that base when you create the PR. To retarget an open PR when the host's update tool takes no base, run `gh pr edit <pr> --base <parent-branch>`. Branch from the default branch only for independent work.

## Title

Use `type(scope): subject`. The squash commit takes this title, and a changelog tool such as release-please may publish it, so write it for a reader of the release notes. In a release-please repo only `feat`, `fix`, `perf`, and breaking changes cut a release and appear in the changelog.

- Type is one of `feat`, `fix`, `perf`, `refactor`, `docs`, `test`, `ci`, or `chore`.
- Scope is the changed area, such as a package, module, or service. Omit it when the change spans the project.
- Write the whole title in lower case, including the first word of the subject. Keep a code symbol in its original case.
- Subject uses the imperative and has no trailing period.
- Name the behavior that changes, or the real symbol that carries it. `fix(server): log the request path instead of the full URI`, not `fix(server): fix logging issue`.

While this skill is loaded, a hook blocks a PR create or edit when the title breaks these rules, and blocks creating a draft. It covers `gh` and the host's tools. Fix the call and run it again.

## Body

Write the body as plain prose, the way you would explain the change to a colleague. The squash commit body is the PR body.

- Open with one to three sentences on why the change exists and what changes for the user or the next maintainer.
- Add a sentence on a decision only when a reviewer would otherwise ask about it.
- State a breaking change in its own sentence that starts with `Breaking:` and names every config key, flag, or API it affects.
- Do not use headings, bold, tables, or checklists. If the repo has a PR template, fill it in and keep the prose inside each section to these rules.
- Do not restate the diff, list files or SHAs, restate the title, or paste verification logs.

Write per `unslop`. Use short declarative sentences, one word for each action, and a plain verb over an `-ing` form.

## Opening

Open every PR ready for review, never as a draft. Read the PR again before you state its status.

Post the URL as `https://github.com/<owner>/<repo>/pull/<number>`. Opening a PR does not start a watch on it. Continue with the remaining work, and check CI and review threads only when asked.
