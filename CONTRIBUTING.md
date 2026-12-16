# Contributing

Start a branch from current main. Use a short, descriptive name.

```sh
git switch main
git pull --ff-only origin main
git switch -c feature/describe-your-change
```

Follow the [local setup](README.md#check-a-checkout-without-aws-access), then run `./scripts/check`. Review the staged diff before committing. Keep local AWS settings, state, credentials and raw plan output out of commits and public PRs.

```sh
git add -p
git diff --cached
git commit -m "Describe the change"
git push -u origin HEAD
gh pr create --draft --base main
```

Stage new files explicitly. If you use a fork, push the branch to your fork and open the PR against this repository's main branch.

## Before merging

- Review the diff and the **Homelab CI / validate** result. CI checks formatting, module validity, workflows and Ansible syntax. It does not run a live plan or deploy.
- For infrastructure changes, review a plan in an authorized environment and summarize replacements or downtime without including private identifiers. Never run untrusted PR code with AWS credentials.
- If main advances, merge the latest origin/main into your branch and push again. Wait for validation on the updated PR.
- Mark the PR ready with `gh pr ready`. Main requires a PR and a passing GitHub Actions `validate` check, including for administrators. No separate reviewer approval is required.

After merging, update local main with `git pull --ff-only origin main` on main. Wait for the push build before using the [manual release command](README.md#release-after-ci).
