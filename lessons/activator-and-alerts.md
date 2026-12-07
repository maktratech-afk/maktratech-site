---
title: Activator and alerts
tag: Fabric
date: 2026-12-07
summary: Send an email or start a job when something happens in your data, with no code.
---

## Before you start

- A source of data: an Eventstream, a Real-Time dashboard or a Power BI report.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Activator** watches your data. When a rule becomes true, it does something. You do not write code. You say: "when this happens, do that."

Examples:

- A card is used more than 5 times in one minute: email the fraud team.
- A new file arrives in storage: start a pipeline.
- A Power BI number falls below a target: post a message in Teams.

## The three parts of a rule

| Part | Question | Example |
|---|---|---|
| **Object** | What am I watching? | Each card number |
| **Condition** | When is it a problem? | Count in 1 minute is more than 5 |
| **Action** | What should happen? | Send an email |

## Steps: an alert from an Eventstream

1. Open your **Eventstream**.
2. Click **Add destination**, then choose **Activator**. Create a new Activator item.
3. Open the Activator. In the left list choose the stream.
4. Click **New rule**.
5. Pick the column to watch (for example `Speed`) and the condition (for example **becomes greater than** `80`).
6. In **Action** choose **Send email** or **Teams message**. Write the message. Use the data columns in the text so the person knows what happened.
7. Click **Save and start**.
8. Watch the **Test** area to see the rule fire on sample events.

## Steps: an alert from a Power BI report

1. Open a report in the Power BI service.
2. Click **Set alert** on a card or chart tile (or **Add alert** in the visual menu).
3. Choose the condition and who to notify.

## Steps: start a pipeline from an event

In the rule's **Action** choose **Fabric item** and pick a pipeline or notebook. This is how a new file in storage can start your load.

## Good habits

- Alert on things people **can act on**. Too many alerts and people stop reading them.
- Add a **time window** so one spike does not send ten emails.
- Name rules clearly, like `fraud_card_velocity_5_in_1min`.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Activator | The Fabric tool that acts on data events. |
| Rule | Object, condition and action together. |
| Action | What happens when the condition is true. |

## Where you use this in the projects

- [Real-time](https://maktratech.com/#/post/proj-13-realtime) raises a fraud alert from a stream.

## Check yourself

Try to answer first. Then open the answer.

??? What are the three parts of an Activator rule?
The object you watch, the condition, and the action.
???

??? Why avoid too many alerts?
People stop reading them and miss the important ones.
???

??? How can an event start a pipeline?
Choose a Fabric item as the action of the rule.
???
