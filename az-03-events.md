---
title: Event Grid: run code when a file arrives
tag: Project
date: 2026-12-07
summary: Create an event subscription and an Azure Function that reacts to new files, with subject filters.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 2 done: a storage account `insuranceadls<initials>` with hierarchical namespace enabled
- Basic idea of a file landing in a container (lesson 2)

## Azure Events (Event Grid)

Storage account 'Events' are powered by Azure Event Grid -- they let a storage account automatically notify other services the instant something happens, rather than relying on scheduled polling.

### Common Storage Event Types

| Event Type | Fires When | Real Use Case |
|---|---|---|
| BlobCreated | A new file is uploaded | New claim document uploaded -> auto-trigger ADF pipeline |
| BlobDeleted | A file is deleted | Log deletion for compliance / audit trail |
| BlobRenamed | A blob is renamed (ADLS Gen2 only) | Track folder reorganization in Bronze/Silver/Gold |
| DirectoryCreated | A folder is created (ADLS Gen2 only) | New policy-year folder auto-created -> notify reporting team |
| DirectoryDeleted | A folder is deleted (ADLS Gen2 only) | Alert if a claims batch is accidentally deleted |

### Scheduled Polling vs. Event-Driven Triggers

| Approach | How It Works | Downside |
|---|---|---|
| Scheduled pipeline | Runs every N minutes, checks for new files | Wasted runs when nothing is new; delay up to N minutes |
| Event-driven (Events) | Pipeline triggers instantly when a file lands | No wasted runs, near real-time processing |

## The hands-on build

### 1. What Events (Event Grid) Solves

Without Events, a newly uploaded file sits in storage untouched until something else notices it -- typically a pipeline running on a fixed schedule. That means a delay between the upload and the moment it gets processed, and wasted scheduled runs when nothing new has actually arrived.

Azure Event Grid removes that delay. The moment a defined change happens in storage -- a file is created, deleted, or (on ADLS Gen2) a folder is created or renamed -- Event Grid pushes a notification immediately to a subscriber, such as an Azure Function. No polling, no fixed schedule, and no wasted checks.

### 1.1 Why This Matters for a Claims Scenario

Claims need fast turnaround. If a customer uploads an accident photo overnight, it should not sit untouched until the next scheduled pipeline run the following morning. An event-driven trigger starts processing within moments of the upload, at any hour.

### 1.2 The Flow

File uploaded to a container (Blob event: BlobCreated) | v Event Grid detects it instantly | v Triggers an Azure Function (Event Grid trigger type) | v Function processes the event (in this case: logs file details)

### 2. What Was Built

### 2.1 The Function

- A new function created using the Event Grid trigger template (a different template from the HTTP trigger used elsewhere)
- Its logic simply logs details about the file that triggered it -- file URL, size, event type, and upload time
- Kept deliberately simple so the event-driven MECHANISM is the clear takeaway, not complex processing logic

### 2.2 The Event Subscription

Created directly on the storage account, under its Events section. This is the piece that actually wires a storage change to the function.

| Setting | Value used | Purpose |
|---|---|---|
| Event Schema | Event Grid Schema | The standard event format |
| Event Type | Blob Created | Fires only when a new file is uploaded, not on deletions |
| Endpoint Type | Azure Function | Delivers the event directly to a function, with authentication handled automatically |
| Subject filtering | Enabled, scoped to one container | Restricts events to a single container rather than the whole storage account |

### 2.3 One-Time Prerequisite

A subscription must have the Microsoft.EventGrid resource provider registered before any Event Subscription can be created on it. This is a one-time step per subscription, done from the subscription's Resource Providers settings.

### 3. Function Code

An Event Grid-triggered function. Unlike an HTTP-triggered function, the second parameter is the event itself, supplied automatically by Azure -- there is no request to parse.

module.exports = async function (context, eventGridEvent) { context.log('New file event received.'); context.log('Event type: ' + eventGridEvent.eventType); context.log('File URL: ' + eventGridEvent.data.url); context.log('File size (bytes): ' + eventGridEvent.data.contentLength); context.log('Uploaded at: ' + eventGridEvent.eventTime); };

### 3.1 What Each Field Means

| Field | What it contains |
|---|---|
| eventGridEvent.eventType | The kind of change that happened, e.g. Microsoft.Storage.BlobCreated |
| eventGridEvent.data.url | The full path of the file that triggered the event |
| eventGridEvent.data.contentLength | The file's size, in bytes |
| eventGridEvent.eventTime | The timestamp of the change, generated by Azure |

### 4. Subject Filtering

Subject filtering narrows down which events actually reach a function, based on the “subject” of the event -- the full path of what triggered it, for example /blobServices/default/containers/claim-documents/blobs/example.csv.

| Filter | Matches | Example use |
|---|---|---|
| Subject Begins With | Events whose path starts with the given text | /blobServices/default/containers/claim-documents/ -- restrict to one container only |
| Subject Ends With | Events whose path ends with the given text | .pdf -- restrict to a specific file type |
| Case-sensitive subject matching | Toggles whether the above two comparisons care about upper/lower case | Left off (default) so .PDF and .pdf are treated the same |

### 4.1 Example: Combining Both Filters

Restricting events to only PDF files landing in one specific container:

| Filter | Value |
|---|---|
| Begins With | /blobServices/default/containers/claim-documents/ |
| Ends With | .pdf |
| Case-sensitive | Off |

### 5. Event Types: Blob Storage vs. ADLS Gen2

ADLS Gen2 supports a wider range of event types than plain Blob Storage, because it has real folder objects rather than a flat namespace.

| Event Type | Available on Blob Storage | Available on ADLS Gen2 |
|---|---|---|
| BlobCreated | Yes | Yes |
| BlobDeleted | Yes | Yes |
| BlobRenamed | No | Yes |
| DirectoryCreated | No | Yes |
| DirectoryDeleted | No | Yes |

This enables scenarios a plain Blob account cannot support at all -- for example, triggering a notification specifically when a new year-folder is created in a data lake, since that requires a real directory object to exist in the first place.

### 6. Confirmed Behavior

After wiring the Event Subscription to the function and uploading a test file into the target container, the function's invocation log confirmed the full chain working automatically, end to end:

- The Event Grid trigger fired immediately following the upload
- The event type was correctly identified as a blob-created event
- The uploaded file's URL, size, and upload timestamp were all correctly read from the event
- The function completed successfully in well under a second from trigger to completion

This confirms the mechanism end to end: a storage change is detected and acted on automatically, with no polling and no scheduled check required.

## Check yourself

Try to answer each question before you open it.

??? When would you use Event Grid and not a schedule?
When work must start because something happened, for example a file arrives or a claim is submitted. A schedule polls on a clock and wastes runs or delays work. An event reacts within seconds.
???

??? Which event types does ADLS Gen2 support that plain Blob storage does not?
BlobRenamed, DirectoryCreated and DirectoryDeleted. Both support BlobCreated and BlobDeleted. The extra events exist because ADLS Gen2 has real directory objects, so you can react when a new year-folder appears in a data lake.
???

??? How do you make a function fire only for PDF files in one container?
Use subject filters: Begins With the container path, for example /blobServices/default/containers/claim-documents/, and Ends With .pdf. Leave case-sensitive matching off so .PDF and .pdf both match.
???
