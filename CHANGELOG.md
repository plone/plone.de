## 1.0.18 (unreleased)

- Upgrade backend to Plone 6.0.17.1, a security release with Zope 5.14.3 and
  docutils 0.23.2. [fredvd]
- Upgrade backend to Plone 6.2.4 on Python 3.13. Remove kitconcept.api,
  kitconcept.contentcreator, and collective.exportimport. [jensens]
- Upgrade frontend to Volto 19.9.0 and Volto Light Theme 8.3.2. The frontend is
  now a pnpm project with the policy add-on in `packages/volto-plonede`. [jensens]
- Upgrade @kitconcept/volto-dsgvo-banner to 4.0.1, so cookie banner blockers no
  longer leave a gray overlay that blocks the site. [jensens]
- Add `kitconcept.voltolighttheme`, so header, footer, and menus are settings of
  the site. An upgrade step fills in the current links. [jensens]
- Upgrade the database after each deploy, with a backup and a way back. Add a
  workflow to check, back up, upgrade, or restore a site. See `UPGRADE.md`.
  [jensens]


## 1.0.17 (2026-12-24)

- Upgrade backend to Plone 6.0.17 on Python 3.11.18 (images, local venv and CI).
  Pin add-ons to the versions running on plone.de. [fredvd]
- Fix testing stack: backend service used the frontend image, and testing deploys
  did not pass the image names. [fredvd]
- Update GitHub Actions to their current major versions (Node 24) and
  kitconcept/docker-stack-deploy to 1.6.0. Only deploy to live from a tag, and
  run the testing workflows when their own workflow file changes. [fredvd]
- Redeploy live: ask for the version to deploy, so a release can be rolled back,
  and use the environment's database settings instead of an ENV_FILE secret. [fredvd]
- Redeploy testing: pass the same variables as the backend and frontend testing
  deploys instead of an ENV_FILE secret, and deploy the latest images. [fredvd]


## 1.0.16 (2025-05-08)

- Parameterise image names and use plone.de everywhere instead of plonede. [fredvd]

## 1.0.15 (2025-05-08)

- Update deploy-tag-release-live workflow with new env_file syntax. [fredvd]

## 1.0.14 (2025-05-08)

- Update Github Action versions. 
- Fix deploy token for testing stack.
- Fix instance-filestorage blobs directive. [fredvd]

## 1.0.13 (2024-09-06)

- Re-release with correct version.txt on the release tag. [fredvd]

## 1.0.12 (2024-09-06)

- Update deps [jonaspiterek]

- Fix image width in logos block [jonaspiterek]

## 1.0.11 (2024-05-06)

- Fix images in logos block [jonaspiterek]

## 1.0.10 (2024-05-06)

- Remove customization and add volto-light-theme [jonaspiterek]

## 1.0.9 (2023-12-21)

- Updated Robots.txt to disallow any /search URL crawling @Molochem

## 1.0.6 (2023-12-14)

- Added kitconcept.seo [Molochem]

## 1.0.5 (2023-07-28)

- Add meta data for google search console [jonaspiterek]

## 1.0.4 (2023-07-10)

- Clean styles. [jonaspiterek]

- Add search design to page search. [jonaspiterek]

## 1.0.3 (2023-07-09)

- Use version.txt tag to release to live instead of sha in release to live workflow. [fredvd]

- Add redeploy-live workflow. [fredvd]

## 1.0.2 (2023-07-09)

- Fix RAZZLE_INTERNAL_API_PATH in frontend stack. [fredvd]

## 1.0.1 (2023-07-09)

- Remove basic_auth from live frontend. [fredvd]

## 1.0.0 (2023-07-09)

- First release to live. [fredvd]
