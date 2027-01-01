# Frontend of plone.de

Volto project with the policy add-on `packages/volto-plonede`.
It uses [Volto Light Theme](https://github.com/kitconcept/volto-light-theme).

## Development

You need Node.js 24, pnpm (through `corepack enable`), and make.

| Command | Purpose |
|---|---|
| `make install` | Check out Volto into `core` and install all packages |
| `make start` | Start the development server on http://localhost:3000 |
| `make build` | Create a production build |
| `make lint` | Run ESLint, Prettier, and Stylelint |
| `make format` | Fix what the linters can fix |
| `make test` | Run the unit tests |
| `make i18n` | Update the translation files |
| `make build-image` | Build the Docker image |

## Change the Volto version

Run `make update-volto VERSION=19.9.0` with the version you want.
The CI and the Docker image read the version from `mrs.developer.json`.
