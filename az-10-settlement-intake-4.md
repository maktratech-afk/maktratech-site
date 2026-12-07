---
title: Settlement intake 4: schedule, monitor and failure alerts
tag: Project
date: 2026-12-07
summary: Run the pipeline every night at 2:00 AM, review runs in Monitor and email on failure.
---

## Overview

The pipeline PL_Settlement_Intake is complete, but it only runs when started manually with Debug. In this part, the pipeline is scheduled to run every night, the runs are reviewed in the Monitor hub, and an email alert is set up for failed runs.

| Stage | What happens |
|---|---|
| Schedule trigger | Run the pipeline every night at 2:00 AM and pass the run date automatically |
| Test the trigger | Make the trigger fire a few minutes from now and review the run |
| Monitor | Review pipeline runs, activity errors, trigger runs, and integration runtime status |
| Alert | Send an email when the pipeline fails |

## Prerequisites
- Parts 1 to 3 completed, with a successful run of PL_Settlement_Intake
- All changes saved and published

## Step 1: Create a schedule trigger

1. Open PL_Settlement_Intake and select **Add trigger** > **New/Edit**.
2. In **Choose trigger**, select **+ New**.
3. Enter:

- Name: TR_Nightly_Settlement

- Type: **Schedule**

- Start date: today’s date

- Time zone: your time zone

- Recurrence: Every **1 Day**

- Advanced recurrence options: Hours 2, Minutes 0

- Activated: **Yes**

4. Select **OK**.
5. On the **Trigger Run Parameters** page, enter the value for runDate:

```text
@formatDateTime(trigger().scheduledTime, 'yyyy-MM-dd')
```

6. Select **OK**.
7. Select **Save all**, then **Publish**.

The trigger passes the scheduled date to the pipeline. A run scheduled for 25 October 2026 at 2:00 AM sets runDate to 2026-10-25, and the pipeline reads from landing/2026/10/25/. The default value of runDate is still used for Debug runs.

A trigger starts running only after it is published.

## Step 2: Test the trigger

### Confirm the trigger

1. Select **Manage** > **Triggers**.
2. Confirm TR_Nightly_Settlement is listed with status **Started**.

### Fire the trigger a few minutes from now

1. Select TR_Nightly_Settlement to edit it.
2. In **Advanced recurrence options**, set Hours and Minutes to about five minutes from the current time in the trigger time zone.
3. Select **OK**, then **Save all** and **Publish**.
4. At the scheduled time, select **Monitor** > **Trigger runs** and confirm that TR_Nightly_Settlement has fired.
5. Select **Monitor** > **Pipeline runs** and confirm a new run of PL_Settlement_Intake with **Triggered by** showing TR_Nightly_Settlement.
6. Open the run parameters and confirm runDate is today’s date.

No files exist in the landing folder for today’s date, so UNTIL_WaitForManifest times out after 10 minutes and FAIL_NoPartnerFiles ends the run with the message Partner files not received for <today’s date>.

### Restore the schedule

1. Edit TR_Nightly_Settlement and set Hours 2 and Minutes 0.
2. Select **OK**, then **Save all** and **Publish**.

## Step 3: Monitor the runs

### Pipeline runs

1. Select **Monitor** > **Pipeline runs**.
2. Select the **Triggered** tab. Debug runs are listed separately on the **Debug** tab.
3. Set the filters: Status **Failed**, Pipeline name PL_Settlement_Intake.
4. Select the pipeline name of the triggered run to open it.
5. Review the activity runs. Switch between **List** and **Gantt** to see the order and duration of each activity.
6. On the FAIL_NoPartnerFiles row, select the error icon. Confirm the message Partner files not received for <date> and error code NO_MANIFEST.

### Trigger runs

1. Select **Monitor** > **Trigger runs**.
2. Confirm TR_Nightly_Settlement shows **Succeeded**.

The trigger run and the pipeline run have separate statuses. A succeeded trigger with a failed pipeline means the schedule worked and the failure happened inside the pipeline.

### Integration runtimes

1. Select **Monitor** > **Integration runtimes**.
2. Confirm the self-hosted integration runtime used for PostgreSQL shows **Running**.

## Step 4: Email alert for failed runs

### Create the alert rule

1. Select **Monitor** > **Alerts & metrics** > **+ New alert rule**.
2. Alert rule name: ALR_Settlement_Failed
3. Severity: **Sev 2**
4. Under **Target criteria**, select **+ Add criteria**.
5. Select **Failed pipeline runs metrics** and enter:

- Dimension Name: PL_Settlement_Intake

- Failure type: select all

- Condition: **Greater than**

- Threshold: 0

- Aggregation type: **Total**

- Period: **5 minutes**

- Frequency: **1 minute**

6. Select **Add criteria**.

### Create the action group

1. Select **Configure notification** > **+ Create new**.
2. Action group name: AG_DataTeam. Short name: DataTeam.
3. Select **+ Add notification**. Name: EmailMe. Select **Email** and enter your email address. Select **Add notification**.
4. Select **Add action group**.
5. Select **Create alert rule**.

### Test the alert

1. Open PL_Settlement_Intake and select **Add trigger** > **Trigger now**.
2. Set runDate to 2026-10-25 and select **OK**.
3. Wait for the run to fail. UNTIL_WaitForManifest times out after 10 minutes because no files exist for that date.
4. Check your inbox for an email from azure-noreply@microsoft.com with a subject starting with **Fired: Sev2**. Check the spam folder if it does not arrive within a few minutes.

Alerts are raised only for triggered runs, including **Trigger now**. Debug runs do not raise alerts.
## Check yourself

Try to answer each question before you open it.

??? Where do you look first when the 2 AM run fails?
The Monitor hub, pipeline runs, then the failed activity and its error text. Use Rerun from failed activity when earlier steps already succeeded.
???

??? How can a pipeline email you when it fails?
Create an alert rule on the failed pipeline runs metric and send it to an action group that emails you. The lesson builds exactly this.
???
