# SleekFlow Messages for Salesforce

This Salesforce DX project recreates the HubSpot `sleekflow-messages` card as a read-only Lightning Web Component for Lead and Contact record pages.

## What It Does

- Reads the primary `Phone` field from the current Lead or Contact.
- Calls SleekFlow through the `SleekFlow_API` Named Credential.
- Shows SleekFlow contact metadata, labels, a conversation link, and the latest 20 messages.
- Supports manual refresh from the Lightning card.

## Salesforce Setup

1. Deploy the metadata in this project to a sandbox or validate before deploying to production.
2. Create or update the `SleekFlow_API` Named Credential with endpoint `https://api.sleekflow.io/api`.
3. Configure the Named Credential/External Credential to send this header on every callout:

   ```text
   X-Sleekflow-Api-Key: <your SleekFlow API key>
   ```

4. Assign the `SleekFlow Messages User` permission set to users who should see the component.
5. Add the `sleekflowMessages` Lightning Web Component to Lead and Contact Lightning record pages.

The API key is intentionally not stored in source control.

### 1. Configure the API Key

The deployed Apex sends the API key with this header:

```text
X-Sleekflow-Api-Key: {!$Credential.Password}
```

That means the SleekFlow API key should be stored as the `SleekFlow_API` Named Credential password.

1. In Salesforce, click the gear icon and open **Setup**.
2. In **Quick Find**, search for **Named Credentials**.
3. Open **Named Credentials**.
4. Click **SleekFlow API** or `SleekFlow_API`.
5. Confirm the URL is:

   ```text
   https://api.sleekflow.io/api
   ```

6. Set **Authentication Protocol** to **Password Authentication**.
7. Set **Username** to any non-empty value, for example:

   ```text
   sleekflow
   ```

8. Set **Password** to the real SleekFlow API key.
9. Uncheck **Generate Authorization Header**.
10. Check **Allow Merge Fields in HTTP Header**.
11. Leave **Allow Merge Fields in HTTP Body** unchecked.
12. Click **Save**.

### 2. Assign the Permission Set

Users need the deployed permission set before they can call the Apex controller from the Lightning Web Component.

1. In Salesforce, click the gear icon and open **Setup**.
2. In **Quick Find**, search for **Permission Sets**.
3. Open **Permission Sets**.
4. Click **SleekFlow Messages User**.
5. Click **Manage Assignments**.
6. Click **Add Assignments**.
7. Select each user who should use the component.
8. Click **Next**.
9. Click **Assign**.
10. Click **Done**.

### 3. Add the Component to Record Pages

Add the component separately to Contact and Lead Lightning record pages.

1. Open any Contact record.
2. Click the gear icon in the top-right Salesforce header.
3. Click **Edit Page**.
4. In Lightning App Builder, search the component list for:

   ```text
   SleekFlow Messages
   ```

5. Drag **SleekFlow Messages** onto the record page.
6. Click **Save**.
7. If prompted, click **Activate**.
8. Choose the desired activation scope, such as **Assign as Org Default** or assign only to the Sales app.
9. Click **Save** and then **Back**.
10. Repeat the same steps from a Lead record page.

If **Edit Page** is not available from the gear menu, open **Setup**, search for **Lightning App Builder**, find the Contact or Lead record page, and click **Edit** there.

## Deploy

Install and authenticate the Salesforce CLI first:

```bash
sf org login web --alias sleekflow-production --set-default
```

For production, validate first. This compiles the metadata and runs the Apex tests without deploying changes:

```bash
sf project deploy validate \
  --source-dir force-app \
  --test-level RunSpecifiedTests \
  --tests SleekflowMessagesServiceTest \
  --tests SleekflowMessagesControllerTest
```

If validation succeeds, deploy the validated package with the job id shown in the validation output:

```bash
sf project deploy quick --job-id <VALIDATION_JOB_ID>
```

For a sandbox or non-production org where a direct deploy is acceptable:

```bash
sf project deploy start \
  --source-dir force-app \
  --test-level RunSpecifiedTests \
  --tests SleekflowMessagesServiceTest \
  --tests SleekflowMessagesControllerTest
```

After deployment, finish the Salesforce setup above: configure the `SleekFlow_API` credential, assign the permission set, and add the component to Lead and Contact record pages.

## Local Tests

```bash
npm install
npm run test:lwc
```

Apex tests should be run in a Salesforce org after deployment, for example:

```bash
sf apex run test --test-level RunSpecifiedTests --tests SleekflowMessagesServiceTest,SleekflowMessagesControllerTest --result-format human
```
