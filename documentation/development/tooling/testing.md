
# Tests and linting

The Rails application uses [RSpec](https://rspec.info) and [RuboCop](https://rubocop.org) for
testing and linting, as well as [Brakeman](https://brakemanscanner.org) for security scanning and
[Slim-Lint](https://github.com/sds/slim-lint) to lint Slim templates.

```bash
# Run tests and linting
bundle exec rake

# Run tests only
bundle exec rspec

# Run linters only
bundle exec rails lint
```

The frontend Javascript code uses [Jest](https://jestjs.io) and [ESLint](https://eslint.org/) for
testing and linting (using [Airbnb rules](https://www.npmjs.com/package/eslint-config-airbnb)), as
well as [Stylelint](https://stylelint.io/) for SASS linting (with the default ruleset):

```bash
# Run tests and linting
yarn test

# Run tests only
yarn run js:test

# Generate a coverage report
yarn run js:test:coverage

# Run JS linter only
yarn run js:lint

# Run SASS linter only
yarn run sass:lint
```

## RSpec parallel testing
The service include [parallel_tests](https://github.com/grosser/parallel_tests) gem, that allows to split the RSpec test
suite run accross multiple CPU cores.

Each group will run against a separate database.
To set it up:

```
RAILS_ENV=test rails parallel:create
```

Some specs read the generated ATS API OpenAPI document, `swagger/v1/swagger.yaml`. It is git-ignored,
and CI generates it before running the specs, so generate it once on a fresh clone and whenever the
ATS API specs or controllers change. Without it about 45 specs fail with `No OpenAPI document` or
`No such file or directory @ rb_sysopen - .../swagger/v1/swagger.yaml`:

```
bundle exec rake rswag:specs:swaggerize
```

To run the test suite in parallel:

```
RAILS_ENV=test rake parallel:spec
```

or
```
RAILS_ENV=test rails parallel:spec
```

or using Spring binstub:
```
parallel_rspec
```

## RSpec test coverage reports
We use the [Simplecov](https://github.com/simplecov-ruby/simplecov) gem for measuring and enforcing our test coverage.

The configuration and minimum coverage requirements are set on the [.simplecov file](/.simplecov)

### How to generate coverage reports locally?

Set `COVERAGE=1` in your environment or as a prefix the full rspec run.

EG: `COVERAGE=1 rspec`

After running the full test suite, the coverage report should be available at the project's `/coverage/index.html` path.

### Finding code coverage on the PR runs

The code coverage is generated as an artifact on the projects Github PR check `test -> Run RSpec Tests in parallel -> Upload coverage report`

When the step is expanded, there is a link to download it as:
`Artifact download URL: https://github.com/DFE-Digital/teaching-vacancies/actions/runs/111111111/artifacts/22222222`

The link will download a `ZIP` file containing the coverage report for the PR tests run.

### Patch coverage alerts

Once having a coverage report generated, `simplecov patch` can be used to alert us about code that we added or changed without test coverage.

This happens automatically in the PRs `test -> Run RSpec Tests in parallel` workflow. To check locally before opening a PR, run the specs for what you changed from an empty report:

```bash
rm -rf coverage; COVERAGE=1 bundle exec rspec <specs>; bundle exec simplecov patch --base origin/main --minimum 100
```

You don't need the full suite: if these specs cover every changed line and branch, the full suite does too. If `patch` reports a miss, add the other specs that exercise that code, or write one.

`patch` on its own reads whatever report is already in `coverage/`, so always empty it first. Uncommitted specs count locally but not on the PR. Per-file floor errors are expected on a subset, and the changes it makes to `.simplecov_baseline.yml` shouldn't be committed.
