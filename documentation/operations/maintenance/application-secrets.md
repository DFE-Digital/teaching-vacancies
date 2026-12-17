## Application secrets

The application requires sensitive configuration which may be specific to each environment. It is stored securely in AWS SSM parameter store.

To read the whole application configuration of an environment (e.g. qa), run:

```
% aws-vault exec SecretEditor -- make qa print-env
```

To edit the application secrets of an environment (e.g. qa), run:

```
% aws-vault exec SecretEditor -- make qa edit-app-secrets
```

You will have the opportunity to verify and confirm before pushing the change. All the secrets are versioned, so in case of issue, a previous version can be restored.

### cloudwatch_slack_hook_url
Terraform variable containing encrypted URL to the Slack webhook. cloudwatch_ops_genie_api_key is not actually used but is commonly set to the same value as cloudwatch_slack_hook_url.
They need to be in an encrypted and base64 encoded format. There currently isn't a way to do this with Terraform, so to work around this:

1. Set `cloudwatch_slack_hook_url` and `cloudwatch_ops_genie_api_key` as their clear text values and apply, making sure to strip the protocol off `cloudwatch_slack_hook_url`.
1. Go to the Lambda function settings within the AWS Console.
1. Under 'Environment Variables', expand 'Encryption configuration' and select 'Enable helpers for encryption in transit'.
1. Select the 'tvs2-\<env\>-cloudwatch-lambda' key.
1. Select 'Encrypt' on both the `opsGenieApiKey` and `slackHookUrl` (or if editing, the one that's changed).
1. Click 'Save'.
1. Reload the page, and copy both of the (now encrypted) values, and replace `cloudwatch_slack_hook_url` and `cloudwatch_ops_genie_api_key` in your terraform variables file.
1. Run a terraform plan to ensure everything has been done correctly (You should not have any changes required for the lambda resource).

### SECRET_KEY_BASE
The secret_key_base is used as the input secret to the application's key generator, which in turn is used to create all MessageVerifiers/MessageEncryptors, including the ones that sign and encrypt cookies. If you change this key, all old signed cookies will become invalid!
In order to generate a new secret key:
1. Run the `rails secret` task from the repo, it will generate a new secret key
1. You need to generate a different key per environment
1. Update `SECRET_KEY_BASE` in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/secrets` files

### DFE_SIGN_IN_PASSWORD and DFE_SIGN_IN_SECRET
* DFE_SIGN_IN_PASSWORD is used to encrypt JWT tokens to authorise a user with DFE sign-in.
* DFE_SIGN_IN_SECRET is OAuth2 client secret. It is only know to the application and the authorising server.

In order to update the password you need to have access to the DSI Manage console, it is specific to the environment (test, preprod, prod). This is the URL for test: https://test-manage.signin.education.gov.uk

__Once you are inside:__
1. Follow the `Service configuration` link
1. Regenerate the `Client secret` (`DFE_SIGN_IN_SECRET` env variable) and `API secret` (`DFE_SIGN_IN_PASSWORD` env variable)
1. Update `DFE_SIGN_IN_SECRET` and `DFE_SIGN_IN_PASSWORD` in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/secrets` files

### Google API Keys
There are several different API keys in use in different environments. There are keys for Google Maps, as well as service accounts for Google Analytics, BigQuery and Google Drive.
- `GOOGLE_LOCATION_SEARCH_API_KEY` is used for both the Google Places API and the Google Geocoding API
- `GOOGLE_API_JSON_KEY` is used for indexing and drive.
   - This key belongs to the `analytics-prod` Service Account in the [Google Cloud APIs and Services Credentials](https://console.cloud.google.com/apis/credentials?project=teacher-vacancy-service).
   - The service account needs to be added as `owner` in the [Google Search Console](https://search.google.com/u/2/search-console/users?resource_id=sc-domain%3Ateaching-vacancies.service.gov.uk) to be able to do Google Index API requests.
- `BIG_QUERY_API_JSON_KEY` is used for writing tables into BigQuery

__NOTE: Keys with `JSON` in the name are `JSON` objects, not simple strings. They will need to be normalized in to `JSON` strings to be used in ENV variables.__

1. Go to the [Google Cloud Console API credentials section](https://console.cloud.google.com/apis/credentials?authuser=1&project=teacher-vacancy-service)
1. Always use your own login if it has sufficient permissions.
    * If it does not, request them on [#digital-tools-support](https://ukgovernmentdfe.slack.com/archives/CMS9V0JQL)
    * Please only use teachingjobs@digital.education.gov.uk as a last resort.

#### For a string-based API key follow this workflow:
1. Click 'CREATE CREDENTIALS' in the toolbar at the top of the page
1. Choose 'API key'
1. Click 'RESTRICT KEY' in the modal that appears
1. In 'Name' give the key a clear, descriptive name including environment details where applicable
1. Under 'Application Restrictions' select 'HTTP referrers (web sites)'
1. Click 'ADD AN ITEM' under 'Website restrictions' and put in desired URL pattern.
1. Under 'API restrictions' choose 'Restrict key'
1. Select the API and access level for the key
1. Create one key per API and environment and use the minimum necessary permission(s) for that key
1. Click 'Save'
1. Copy your new key from the table and update it in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/secrets` files
1. Do a rolling restart on the updated environment for the application
1. Check that everything works as expected
1. Delete the old API key from the Credentials table in the Google Cloud console
1. Notify anyone who needs to know that the key has been changed

#### For a `JSON` API keys follow this workflow:

##### To change a key on an existing service account (most common scenario):
1. You are now back on the dashboard. Find your new service account and click on it.
1. Click 'ADD KEY'
1. Pick 'Create new key'
1. Choose 'JSON' and click CREATE
1. The new key will be automatically downloaded. Once you have it, you can click 'CLOSE' on the modal
1. If you are on a mac, the easiest way to get the key into an `ENV` friendly format is using the `jq` tool. In a terminal:
    ```bash
    brew install jq
    cd <key download directory>
    jq -c . teacher-vacancy-service-<some UID>.json | pbcopy
    ```
1. Copy the full body of the new key as a json string (not necessary if you used `...| pbcopy` in the `jq` example, above)
1. Paste the full string of the new key in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/BIG_QUERY_API_JSON_KEY` or `/teaching-vacancies/<env>/app/GOOGLE_API_JSON_KEY` files
1. Do a rolling restart on the updated environment for the application
1. Check that everything works as expected
1. Delete the old key from the 'Keys' section in the Service Account window
1. Notify anyone who needs to know that the key has been changed

##### To create a new service account (usually not necessary):
1. Click 'CREATE CREDENTIALS' in the toolbar at the top of the page
1. Choose 'Service Account'
1. In 'Service account name' give the account a clear, descriptive name including environment details where applicable
1. Add a concise description of what the service account is for and what environments it is to be used in 'Service account description'.
1. Click 'Create'
1. Add at least one role to restrict the service account to a service. Use the minimum necessary permission(s) for the role.
1. Click 'Continue'
1. So far, our service account have not required user or group access, so you can skip the next step (click 'DONE'). This may change in the future.


### ORDNANCE_SURVEY_API_KEY
Used for geocoding.
The key cannot be revoked through the portal. Contact Ordnance survey support.

To create a new key:
1. Connect to https://developer.ordnancesurvey.co.uk/
1. Navigate to My Keys > Add a new key
1. Enter key name, select `OS Names API` and click `Save Key`
1. Update `ORDNANCE_SURVEY_API_KEY` in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/secrets` files

### SENTRY_DSN and SENTRY_FRONTEND_DSN

Two separate DSNs for Sentry:
- `SENTRY_DSN` is used by the `sentry-ruby` gem
- `SENTRY_FRONTEND_DSN` is used to track Javascript errors

They don't necessarily need to be separate, but as `SENTRY_FRONTEND_DSN` must by definition be
public, this gives us some kind of separation. These are identical for all environments for the sake
of simplicity, and `Rails.application.configuration.app_role` is used to set Sentry's concept of
environment.

Locally, you shouldn't need those API keys as you wouldn't want to do error tracking, but you can
set them for testing purposes in `.env.local` if needed.

To rotate keys:
1. Go to https://sentry.io/settings/teaching-vacancies/projects/teaching-vacancies/keys/
1. Revoke/recreate the key you want to change
1. Update the values in Parameter Store in all of the environments' secrets files

### SKYLIGHT_AUTHENTICATION
Used by the app to report performance data to [Skylight](https://www.skylight.io/).
Managed by digital-tools.

### NOTIFY_KEY
Used to integrate with the GovUK Notify API.
1. Access https://www.notifications.service.gov.uk/
1. Navigate to API integration > API keys
1. Click `Revoke` on the old key
1. Click Create an API key
1. Add a specific name, select the type of key and click `Continue`
1. Update `NOTIFY_KEY` in [AWS Systems Manager Parameter Store](https://eu-west-2.console.aws.amazon.com/systems-manager/parameters/?region=eu-west-2&tab=Table) `/teaching-vacancies/<env>/app/secrets` files

## Rotating keys after a security incident

The entries below cover the secrets that aren't described above. They are used by the
[emergency shutdown](emergency-shutdown.md) runbook, which also gives the order to rotate in. Where
the provider's own process isn't described here, rotate the secret in the provider's console and update
its value in Parameter Store.

### GitHub Actions secrets
Repository and environment secrets used by the workflows, set under the repository's
**Settings > Secrets and variables > Actions**:
- `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`: create a new access key for the user in IAM, update both
  secrets, then delete the old key. Do this first if you suspect the workflows' AWS access.
- `RAILS_MASTER_KEY`: see below. It must match the value in Parameter Store.
- `HTTP_BASIC_USER` and `HTTP_BASIC_PASSWORD`, `TEAMS_WEBHOOK_URL` and `TEAMS_WEBHOOK_URL_INFRA`: replace
  at the source and update the secrets.
- `AZURE_CLIENT_ID`, `AZURE_SUBSCRIPTION_ID` and `AZURE_TENANT_ID` identify the Azure login the
  workflows use. They are not passwords. To cut the workflows' access to Azure, ask the platform team.

### RAILS_MASTER_KEY and `config/credentials.yml.enc`
The master key decrypts `config/credentials.yml.enc`, which holds the One Login key pair. The file
is in the repository, so anyone with the old master key can read every earlier version of it. A new
master key is not enough: **replace the secrets inside the file as well.**

1. Show the current contents with `bin/rails credentials:show`. Keep the output out of the repository.
1. Delete `config/credentials.yml.enc` and `config/master.key`, then run `bin/rails credentials:edit`. Rails
   creates a new key and file.
1. Add the contents back, replacing the secrets that need it (for example the One Login key pair, below).
1. Put the new key in `RAILS_MASTER_KEY` in the GitHub Actions secrets and in Parameter Store, in
   `/teaching-vacancies/<env>/app/secrets` for each environment. There is one credentials file, so every
   environment must use the same key.
1. Commit the new `config/credentials.yml.enc` and deploy. The image build needs the new key, so
   the key and the file must change together.

### GOV.UK One Login key pair
The public and private keys are `one_login.public_key` and `one_login.private_key` in the credentials file.
1. Generate a new key pair.
1. Replace both values with `bin/rails credentials:edit`.
1. Register the new public key with One Login (see [GOV.UK One Login](../../service/users/govuk-one-login.md)).
   Jobseekers can't sign in until this is done.

### Azure database, Redis and storage credentials
`DATABASE_URL`, `REDIS_CACHE_URL` and the documents and images storage connection strings are created by
Terraform, not stored by hand in Parameter Store. Rotate the credential in Azure, then run a reviewed Terraform
plan and redeploy so the application picks up the new values. Ask the platform team if you are unsure.

### Publisher ATS API client keys
Each client has an `api_key` that vendors use to call the Publisher ATS API. Rotate with
`PublisherAtsApiClient#rotate_api_key!`, or with the rotate action in the support console for that client.
Both need the application running. Pass the new key to the vendor through a trusted channel.

### Other keys
Rotate in the provider's console, or generate a new random value for secrets we make ourselves
(`rails secret`), then update Parameter Store:
- `FIND_A_JOB_FTP_PASSWORD`, `ZENDESK_API_KEY`, `SMTP_PASSWORD`
- `RECAPTCHA_V2_SECRET_KEY`, `RECAPTCHA_V2_SITE_KEY`, `RECAPTCHA_V3_SECRET_KEY`, `RECAPTCHA_V3_SITE_KEY`
- `HTTP_BASIC_PASSWORD` and `SWAGGER_PASSWORD`
- `SUBSCRIPTION_KEY_GENERATOR_SECRET`: breaks any legacy subscription links still in use.

### Lockbox master key
It encrypts the personal data columns (for example job references, self-disclosures and names). **Don't
rotate it in a hurry**: rotating means re-encrypting every encrypted column. If it may have leaked, treat
the encrypted personal data as exposed, follow the department's data breach process, and plan a
re-encryption with the team. See
[ADR 0017](../../adr/0017_stop_encrypting_individual_database_fields.md).
