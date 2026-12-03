# Presenter guide: a git workflow from laptop to production

Allow about 45 minutes. Every command is copy-pasteable. Windows users: use **Git Bash** or a
**WSL** terminal, and Docker Desktop with the WSL2 backend.

## The big picture (put this on screen first)

```
feature/*  ──PR──▶  develop  ──PR──▶  staging  ──PR──▶  main
  local              dev              staging          production
  :8080              :8081            :8082            :8083 (+ ngrok)
```

- **main** is always what is in production. Nobody pushes to it directly.
- **staging** is the release candidate: what QA and stakeholders review.
- **develop** collects finished features; the dev environment shows the latest integrated work.
- **feature/\*** branches are where the actual work happens, one per change.
- Code moves *up* only through pull requests. Deploys always ship what is on GitHub, never a laptop.

---

## 0. Before the audience arrives

```bash
# Mac
colima start                       # or open Docker Desktop
# Windows: start Docker Desktop

git clone https://github.com/cmarini26/gitflow-example.git
cd gitflow-example
docker compose pull                # so the image download doesn't happen live

./scripts/deploy.sh dev
./scripts/deploy.sh staging
./scripts/deploy.sh production
```

Open four browser tabs: localhost:8080, :8081, :8082, :8083. All show version 1.0.0.

## 1. Local development, in a container

```bash
docker compose up
```

Talking points:
- The app runs inside a Linux container with a pinned PHP version (`docker-compose.yml`). Everyone on
  the team, on Mac or Windows, gets the identical runtime. "Works on my machine" goes away.
- The code lives on your laptop and is mounted into the container. Edit in your IDE, refresh the browser.
- The grey **LOCAL** banner shows you are looking at your own working copy, with your current branch and commit.

## 2. Branching: start a feature

```bash
git switch develop
git pull
git switch -c feature/new-greeting
```

Refresh localhost:8080: the branch now says `feature/new-greeting`.

Talking point: a branch is just a movable label on a commit. Creating one is instant and free, so
make one for every change.

## 3. The staging *area* (not the staging *branch*)

Point out the naming clash: git's **staging area** (the index) is where you assemble a commit.
The **staging branch/environment** is a deployment target. They are unrelated.

Edit `public/index.php`: change the default greeting `'Hello from the gitflow demo'` to something new,
and add a line to `README.md`. Then:

```bash
git status                         # two modified files, nothing staged
git add public/index.php           # stage only one of them
git status                         # one staged, one not
git diff --staged                  # exactly what will be committed
git add -p README.md               # stage hunk-by-hunk (answer y/n)
git commit -m "Change the greeting"
git log --oneline --graph --all
```

Note: the local container sets its own greeting from `.env` if you created one. Delete `.env` or
edit it so the code change is visible at :8080.

## 4. Push and open a pull request into develop

```bash
git push -u origin feature/new-greeting
gh pr create --base develop --title "Change the greeting" --body "Demo feature"
```

On GitHub, show:
- The diff and where reviewers comment.
- The **CI** check (`php -l`) running automatically on the PR.
- Merge it (button, or `gh pr merge --merge`).

Deploy dev and refresh :8081 (blue banner):

```bash
./scripts/deploy.sh dev
```

Talking point: dev now shows *everyone's* merged work together. This is where integration problems
show up first.

## 5. Promote to staging and share it

```bash
gh pr create --base staging --head develop --title "Release 1.1.0 candidate" --body "Promote develop to staging"
gh pr merge develop --merge        # or use the button; protection requires a PR
./scripts/deploy.sh staging        # orange banner at :8082
./scripts/tunnel.sh staging        # copy the https://….ngrok-free.app URL
```

Have someone open the ngrok URL on their phone. Talking point: staging is the QA/stakeholder
sign-off environment, and it should mirror production as closely as possible.

## 6. Release to production

Bump the version on a release branch so the change goes through review like everything else:

```bash
git switch staging && git pull
git switch -c release/1.1.0
echo "1.1.0" > VERSION
git commit -am "Release 1.1.0"
git push -u origin release/1.1.0
gh pr create --base main --title "Release 1.1.0" --body "Ship it"
gh pr merge --merge

git switch main && git pull
git tag -a v1.1.0 -m "Release 1.1.0"
git push origin v1.1.0

./scripts/deploy.sh production     # green banner at :8083, version 1.1.0
./scripts/tunnel.sh production     # public URL
```

Then merge `main` back down so staging and develop carry the version bump:

```bash
gh pr create --base staging --head main --title "Back-merge 1.1.0" --body "" && gh pr merge main --merge
gh pr create --base develop --head staging --title "Back-merge 1.1.0" --body "" && gh pr merge staging --merge
```

Talking points: production only ever receives code that has passed dev and staging. The tag
`v1.1.0` marks exactly what shipped, forever.

## 7. A merge conflict, live

```bash
git switch develop && git pull
git switch -c feature/greeting-a
# edit the greeting to "Hello A"
git commit -am "Greeting A" && git push -u origin feature/greeting-a

git switch develop
git switch -c feature/greeting-b
# edit the same line to "Hello B"
git commit -am "Greeting B" && git push -u origin feature/greeting-b

gh pr create --base develop --head feature/greeting-a --title "Greeting A" --body "" && gh pr merge feature/greeting-a --merge
gh pr create --base develop --head feature/greeting-b --title "Greeting B" --body ""
# GitHub reports a conflict. Resolve it locally:
git fetch origin
git merge origin/develop           # conflict markers appear in public/index.php
# edit the file, keep the version you want, remove the <<<<<<< ======= >>>>>>> markers
git add public/index.php
git commit
git push
gh pr merge --merge
```

Talking point: a conflict is git asking a human to choose. It is normal, not an error.

## 8. Hotfix: production is broken, right now

```bash
git switch main && git pull
git switch -c hotfix/typo
# fix something small
git commit -am "Fix typo"
git push -u origin hotfix/typo
gh pr create --base main --title "Hotfix: typo" --body "" && gh pr merge --merge
git switch main && git pull && git tag -a v1.1.1 -m "Hotfix" && git push origin v1.1.1
./scripts/deploy.sh production
```

Then back-merge `main → staging → develop` as in step 6, so the fix is not lost by the next release.

Talking point: a hotfix skips the queue (it branches from `main`, not `develop`) but it still goes
through a PR and CI.

## 9. Rollback

```bash
./scripts/deploy.sh production v1.0.0     # back to the old release in seconds
./scripts/deploy.sh production            # forward again to the tip of main
```

Talking point: because every release is a tagged commit and every deploy is a fresh copy, rolling
back is deploying an older tag.

## 10. Wrap-up

- Here we ran `deploy.sh` by hand. In a real team, a CI/CD pipeline (GitHub Actions, etc.) runs it
  automatically when `develop`, `staging` or `main` changes, often with an approval step before production.
- Our "servers" were folders on this laptop exposed with ngrok. Real ones are cloud VMs or
  containers, but the flow is identical: build from a known commit, swap it in, keep the old one for rollback.

Clean up: `./scripts/stop.sh` and `docker compose down`.

---

## Appendix A: a full VM instead of Docker (Multipass)

If you want to show a real virtual machine, Canonical's Multipass runs Ubuntu VMs on Mac and Windows:

```bash
# install: brew install --cask multipass   (Windows: installer from multipass.run)
multipass launch --name devbox 24.04
multipass mount . devbox:/home/ubuntu/app
multipass exec devbox -- sudo apt-get update
multipass exec devbox -- sudo apt-get install -y php-cli
multipass exec devbox -- php -S 0.0.0.0:8000 -t /home/ubuntu/app/public
multipass info devbox              # open http://<IPv4>:8000
```

Docker is the recommended path: it starts in seconds and the setup is a file in the repo.

## Appendix B: how the environments are wired

- `scripts/deploy.sh <env> [ref]` keeps a mirror of the GitHub repo in `~/gitflow-envs/.mirror.git`,
  exports the requested branch/tag into `~/gitflow-envs/<env>/releases/<timestamp>/`, writes a
  `release.json`, and restarts a PHP server for that env. The last 5 releases are kept.
- Logs: `~/gitflow-envs/<env>/server.log`. Stop servers: `./scripts/stop.sh`.
- `main` and `staging` are protected on GitHub: changes need a pull request with a passing CI check.
