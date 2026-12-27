# Contributing

How to test a change to shortstack, and how it becomes a release.

## Test a change

Run the unit tests from the root of the repository:

```sh
swift test             # reading the shortcuts, and where windows go
tests/install          # the menu items of the shortcuts file
.github/scripts/test   # the release and lint scripts
```

A workflow runs them on each pull request.

Code that talks to macOS, such as moving a window or registering a key, has no tests. To
try it, build and start the apps with `./install`. This replaces the apps you have
installed, and a change in `src/` means that you
[renew the permission](docs/permission.md#renew-the-permission-after-an-update). To go back
to the version from Homebrew, run `shortstack apply`. Until then, run `./install` after you
edit your shortcuts: `shortstack apply` replaces your build.

## Name commits and pull requests

Commits and pull request titles follow
[Conventional Commits](https://www.conventionalcommits.org). A check on each pull request
enforces it. For example: `fix: size a window before and after moving it`.

The type decides the next version:

| Type                             | Version that goes up            |
| -------------------------------- | ------------------------------- |
| `fix`, `perf`                    | Patch                           |
| `feat`                           | Minor                           |
| Any type with `!` before the `:` | Major, or minor before 1.0      |
| Any other                        | None: it makes no release alone |

## Release

Each merge to `main` runs the tests, and then a job that reads the commits since the last
release. If they call for a release, it:

1. Tags the commit and publishes the release, with the apps for Apple silicon attached.
   `.github/scripts/package` builds them from that commit.
2. Updates the formula in
   [homebrew-shortstack](https://github.com/jaimebuildsthings/homebrew-shortstack), with
   the sha256 of the apps.

- To change the formula, edit `.github/formula/shortstack.rb` here, not in the tap.
- The last release is the one that the formula in the tap installs. A tag alone does not
  make a release.
- If the job tags a release and then fails, run the failed job again to finish it.
- `brew install --HEAD shortstack` installs the source of `main`, and `shortstack apply`
  then builds it.
