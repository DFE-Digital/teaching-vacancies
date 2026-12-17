# Emergency shutdown

How to take Teaching Vacancies offline **fast**, without losing data, for example during an attack or
when told to stop the service. Any developer can do this. You don't need sign-off first: stop the
service, then tell the team.

> **Maintenance mode is not a kill switch.** [Maintenance mode](maintenance-mode.md) only swaps the
> public page. The application and the worker keep running behind it, and the app stays reachable on a
> temporary `teacherservices.cloud` hostname. Use the steps below instead.

## What stops, and what is kept

`emergency-stop` scales the **web** and **worker** deployments to 0. That stops:

- the public site, jobseeker and publisher sign-in, and the support console
- the Publisher ATS API
- the direct `teacherservices.cloud` hostname
- everything that runs in the worker: emails, job alerts, imports and exports, recurring tasks

Nothing is deleted. The database, the Azure storage accounts and the queued jobs are not touched.
Jobs that were running when the worker stopped get a short grace period, then go back to the queue.
A job killed part-way can run again, so check for failed jobs when you restore.

Users see the CloudFront "offline" page ([Offline site](offline-site.md)), because CloudFront shows it
when the origin returns 502, 503 or 504. Review apps don't go through CloudFront, so they return a plain
503.

## Steps

### 1. Announce a freeze

Tell the team (in the team's chat channel) that the service is being stopped and that **nobody should
merge or deploy**. Any deploy runs Terraform, which sets the replica counts and ingress back and
brings the service back up. Keep the freeze until the restore is finished.

### 2. Get production access

Production commands need the `s189 TV production PIM` role, and a second person has to approve it.
Request it now and carry on with step 5 while you wait. See
[Getting Production access on Azure Platform](../infrastructure/hosting.md#getting-production-access-on-azure-platform).

**If a command fails with `Forbidden`** (or asks you to log in), log in to Azure with `az login`, as
described in [Login from Azure Console](../infrastructure/hosting.md#login-from-azure-console), then run
the command again. You don't need to get the cluster credentials yourself: the `make` commands on this
page do that. In production, also check that your PIM role has been approved and hasn't expired.

### 3. Stop

```
make production emergency-stop CONFIRM_PRODUCTION=YES
```

The command prints the deployments with their replica counts. Both should be at `0/0`. If either
one isn't, or kubectl reports an error, say so in the team channel straight away and run the command
again. It is safe to repeat.

### 4. Check

- The command's table shows `0/0` for both deployments. Run it again to see it again.
- Open the public site. You should see the offline page ("Sorry, there is a problem with the service").
- `https://teaching-vacancies-production.teacherservices.cloud/check` should return an error, not `200`.

### 5. Fallback if you can't get production access quickly: block at CloudFront

This route stops public traffic without Azure access. It needs the AWS `Deployments` or
`Administrator` role (see [AWS roles](../infrastructure/aws-roles-and-cli-tools.md)).

1. In the AWS console, open **WAF & Shield**, **Web ACLs**, choose scope **Global (CloudFront)**, and
   open `teaching-vacancies-production-waf` (staging and QA have their own, for testing).
2. Add your own rule with these values:

   | Field | Value |
   |---|---|
   | Action | **Block** |
   | Rule name | `emergency-block-all` |
   | If a request | matches the statement |
   | Inspect | URI path |
   | Match type | Starts with string |
   | String to match | `/` |
   | Text transformation | None |
   | Custom response | **Enable**, response code **503** |
   | Response body | Create a custom response body |
   | Response body name | `problem-with-service` (copy and paste it: spaces aren't allowed) |
   | Content type | **HTML**, with the body below |

   ```html
   <!DOCTYPE html>
   <html lang="en">
   <head><meta charset="utf-8"><title>Sorry, there is a problem with the service</title></head>
   <body>
     <h1>Sorry, there is a problem with the service</h1>
     <p>Please try again later.</p>
     <p>Email teaching.vacancies@education.gov.uk if you would like more information or support.</p>
   </body>
   </html>
   ```

3. Make sure the rule is **first** in the rule order (priority 0), and save.
4. Open the public site. You should see the message above.

Without the response body, a 503 shows only the browser's own "This page isn't working" error. Without the
custom response, users see CloudFront's "403 ERROR, the request could not be satisfied" page.

**The rule stays until you remove it by hand.** Don't expect a deploy to remove it.

> **Limits of this route**
> - It does **not** cover the direct origin hostname `teaching-vacancies-production.teacherservices.cloud`,
>   which skips CloudFront. The application keeps running there. It redirects ordinary page requests to the
>   public address, but that is not a security barrier.
> - It doesn't stop the worker.
>
> Get production access and do steps 2 to 4 as soon as you can.

### 6. Rotate keys, if it's a security incident that needs it

Do this **while the service is still stopped**, and before you restore, so an attacker never meets a
working app with the old keys. Skip it if the stop isn't about a possible leak.

Rotate in this order. How to rotate each key is in
[Application secrets](application-secrets.md). The notes say what breaks when you rotate it.

1. **Ways back into our infrastructure.** The GitHub Actions secrets, in particular `AWS_ACCESS_KEY_ID` and
   `AWS_SECRET_ACCESS_KEY`, `RAILS_MASTER_KEY`, `HTTP_BASIC_USER` and `HTTP_BASIC_PASSWORD`, and the
   Teams webhooks. Revoke any AWS users or access keys you suspect.
2. **`RAILS_MASTER_KEY` and the credentials file** (`config/credentials.yml.enc`, which holds the One Login
   private key). The file is in a public repo, so anyone with the old master key can read every past
   version of it. Replace the secrets **inside** the file, not just the key. The change is a commit,
   so it goes out in the restore deploy (step 7).
3. **Data store credentials**: the Postgres password, Redis, and the documents and images storage
   account keys. These are created by Terraform in Azure. Rotate them through a reviewed Terraform plan, and
   redeploy.
4. **App signing secrets.** `SECRET_KEY_BASE` signs every user out, and signed links in emails already sent
   stop working. `SUBSCRIPTION_KEY_GENERATOR_SECRET` breaks any legacy subscription links still in use.
5. **Identity providers.** The DfE Sign-in client secret and API secret (`DFE_SIGN_IN_SECRET`,
   `DFE_SIGN_IN_PASSWORD`), and the GOV.UK One Login key pair. The new public key has to be registered with
   One Login before jobseekers can sign in again.
6. **Third-party services**: Notify, Google (Maps, Analytics, BigQuery, Drive), Ordnance Survey, Sentry,
   Zendesk, SMTP, the Find a Job FTP, reCAPTCHA, basic auth and Swagger.
7. **ATS API client keys.** Rotate each `PublisherAtsApiClient` key, then send the new keys to the vendors
   through a trusted channel. This needs the app, so see "Opening a window to inspect or rotate" below.
8. **The Lockbox key: don't rotate it in a hurry.** It encrypts personal data columns, and rotating it
   means re-encrypting every one of them. If it may have leaked, treat the encrypted personal data as
   exposed: that is a data breach, so follow the department's breach process, and plan a re-encryption
   with the team ([ADR 0017](../../adr/0017_stop_encrypting_individual_database_fields.md)).

Write down what you rotated, and when, in the incident record.

#### Opening a window to inspect or rotate

`make <env> railsc` and the support console both need a running web pod, and there are none while the
service is stopped. If you need one for the ATS keys (item 7 above), or for the queue check in
"Restore":

1. Add the CloudFront block rule from step 5 first, so the public can't reach the app.
2. `make production scale-app REPLICAS=1 CONFIRM_PRODUCTION=YES`. **Don't start the worker.**
   Wait for the pod to start before opening the console. If `railsc` fails straight away, try again shortly.
3. Do what you need to, then run `make production emergency-stop CONFIRM_PRODUCTION=YES` again.

The one pod is still reachable on the direct `teacherservices.cloud` hostname during this window.
Keep it as short as you can.

To rotate every ATS key in a console (`make production railsc CONFIRM_PRODUCTION=YES`):

```ruby
PublisherAtsApiClient.find_each(&:rotate_api_key!)
```

### 7. Restore

Only do this when it is safe to run the service again.

1. **Were the compromised keys rotated** (step 6), and is the cause dealt with? If not, don't restore.
2. If you added the CloudFront block rule, **remove it** (the same page as step 5).
3. Check the queue before the worker starts. You need a web pod for this: see "Opening a window to inspect
   or rotate". In `make production railsc CONFIRM_PRODUCTION=YES`:

   ```ruby
   [SolidQueue::ReadyExecution, SolidQueue::ClaimedExecution, SolidQueue::FailedExecution].map(&:count)
   ```

   Queued jobs will all run in a burst when the worker starts. Recurring tasks that were due
   during the outage are skipped, not caught up. Don't delete queued jobs: that loses data.
4. If step 6 changed `config/credentials.yml.enc` or Terraform, **deploy first**: lift the freeze for that
   one change, and let the deploy finish. A deploy restores the replica counts itself, so you can skip
   the next step.
5. Otherwise run:

   ```
   make production emergency-restore CONFIRM_PRODUCTION=YES
   ```

   It sets the replica counts from `terraform/workspace-variables/production.tfvars.json` (currently 8 web
   and 4 worker) and prints the deployments.
6. The table can show `0` under `READY` at first, because the pods are still starting. Wait, then check that
   both deployments are fully ready (run `emergency-restore` again to reprint the table; it is safe to repeat),
   that `https://teaching-vacancies.service.gov.uk/check` returns 200, and that you can search for a job.
7. Look for failed jobs from the stop (`SolidQueue::FailedExecution`) and re-run any that matter.
8. **Lift the freeze** and tell the team.

If `emergency-restore` doesn't work, redeploy the current image tag with the
[Deploy App via workflow Dispatch](https://github.com/DFE-Digital/teaching-vacancies/actions/workflows/deploy_app_via_workflow_dispatch.yml)
workflow. Terraform then sets everything back.

## Testing this runbook

The Makefile targets work on every environment. If you get `Forbidden`, run `az login` (see step 2).
Try them on a review app first:

```
make review pr_id=NNNN emergency-stop
make review pr_id=NNNN emergency-restore
```

On a review app, `emergency-stop` and `emergency-restore` took effect almost immediately, and the stopped app
showed a "no server is available" message. Production has more pods and hasn't been timed.

Review apps run 1 web and 1 worker, QA and staging run 2 and 2. Look at the table each command prints.
On QA and staging, also check the CloudFront offline page while the app is stopped. To test the WAF rule in
step 5, use the QA or staging web ACL, and remove the rule when you finish. The origin hostnames for QA and
staging include `.test`, for example `teaching-vacancies-staging.test.teacherservices.cloud`.
