# Stop encrypting individual database fields

**Date: 2026-12-04**

## Status

**Decided**

## Context and Problem Statement

We encrypt many personal data fields individually with [Lockbox](https://github.com/ankane/lockbox),
through `has_encrypted`. Each field is stored in a `<field>_ciphertext` column and decrypted by the
Rails application when it loads a record. We adopted Lockbox before Rails 7 introduced Active Record
encryption, and have carried on the practice since. We have not identified a requirement that asks
for it.

Much of this data is needed in BigQuery, for dashboards and reports, and for the matching against TRS
records that we plan to build there. Today it gets there through the
[DfE Analytics](https://github.com/DFE-Digital/dfe-analytics) gem. The gem runs inside Rails, so it
reads the decrypted attributes and sends them under their plain names. `config/analytics.yml` lists
what is exported, `config/analytics_hidden_pii.yml` marks what BigQuery must hide, and
`config/analytics_blocklist.yml` keeps the ciphertext columns out.

DfE is rolling out [Airbyte](https://airbyte.com/) to replicate service databases into BigQuery,
and Teaching Vacancies is due to move to it. Airbyte reads PostgreSQL directly, without going
through Rails, so it cannot decrypt these columns. BigQuery would receive ciphertext, which is of no
use to us there.

How do we keep this data usable in BigQuery once it is replicated by Airbyte?

## Decision Drivers

- DfE's move to Airbyte for getting service data into BigQuery.
- Dashboards, reports and the planned matching need these values in readable form.
- Field-level encryption is not a departmental requirement. We know of no other DfE service that
  does it; they typically hold personal data in plain text in a secured database.
- The managed database already protects the data: Azure Database for PostgreSQL encrypts storage
  and backups at rest, and access to it is restricted.
- The encryption key should not be copied into other systems.

## Considered Options

- **Keep Lockbox, and keep sending these tables through DfE Analytics.** Rejected: it does not fit
  the move to Airbyte, and would leave us running two pipelines.
- **Replace Lockbox with Rails Active Record encryption.** Rejected: values are still encrypted by
  the application, so Airbyte would still replicate ciphertext.
- **Keep the columns encrypted and decrypt them in BigQuery.** Rejected: the key would have to leave
  the application, widening who can read the data, and we would have to reimplement Lockbox
  decryption outside Ruby.
- **Decrypt inside PostgreSQL, for Airbyte to read through a view.** Rejected: the database would
  need the key, which removes most of what field encryption protects against.
- **Leave the encrypted columns out of replication.** Rejected: we would lose data that the
  dashboards, reports and planned matching depend on.
- **Store these fields in plain text.** Chosen.

## Decision Outcome

We will **stop encrypting individual database fields** and store them in plain text in PostgreSQL.
We rely on the database's encryption at rest and access controls to protect them there, and on
hidden PII handling to protect them in BigQuery. The department's technical and security leads
support this.

This applies to every `_ciphertext` column in `db/schema.rb`.

Teaching Vacancies cannot move to Airbyte until the data has been migrated. The migration is not
urgent: it will be scheduled to fit the department's plans for moving the service to Airbyte and
Dataform, expected next year. Until then, existing encrypted fields stay as they are and keep
reaching BigQuery through DfE Analytics.

### Migration outline

1. Add a plain text home for each encrypted field. The obvious column name is the same as the
   Lockbox attribute name, so the migration work needs to design how both coexist.
2. Keep new writes consistent while copying existing values across, with a rake task calling a
   tested service, not a schema migration. Follow `online_migrations` patterns for large tables.
3. Verify the copied data, then switch the models off `has_encrypted`.
4. Drop the `_ciphertext` columns and remove their entries from `config/analytics_blocklist.yml`.
5. Remove the `lockbox` gem and its master key once nothing uses them. Keep the key for as long as
   any backup we might restore still holds ciphertext.

Rich text bodies are encrypted too (`Lockbox.encrypts_action_text_body`) and are not currently sent
to BigQuery. They are covered by this decision, but the migration work should confirm how to move
them, and whether they should be replicated at all.

### Safeguards

- Before Airbyte replicates a formerly encrypted field, it must be listed in
  `config/analytics_hidden_pii.yml`, and we must have checked that BigQuery restricts access to it
  in the replicated tables.
- Personal data fields must stay in `config/initializers/filter_parameter_logging.rb`, which also
  drives Sentry scrubbing.
- Schema changes must go through the data and schema checklist in the pull request template.

### Positive Consequences

- Removes the blocker to moving to Airbyte.
- Simpler models and schema, and eventually one less gem and secret to manage.
- These fields can be queried and indexed in SQL.

### Negative Consequences

- We lose a layer of defence. Anyone who can read the database, a dump or a restored backup can
  read this personal data, including special category and criminal record information. Access to
  database consoles, dumps and backups matters more.
- In BigQuery, protection depends on the hidden PII configuration being complete and correct.
- Migrating this many columns of live data takes care and effort.
