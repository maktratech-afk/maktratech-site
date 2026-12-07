---
title: Tenant and admin settings that matter
tag: Fabric
date: 2026-12-07
summary: The admin switches that decide who can do what in Fabric, explained simply.
---

## Before you start

- You can open the Fabric website (see "Finding your way around the Fabric portal").
- To change settings you need the Fabric Administrator role. Without it you can still read this lesson and ask your admin.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Your company has one **tenant**. The admins can turn features on or off for the whole tenant. These switches are called **tenant settings**. If something in Fabric is missing for you, a tenant setting is often the reason.

## Steps: find the settings

1. Open **app.fabric.microsoft.com** and sign in.
2. Click the **gear icon** at the top right.
3. Click **Admin portal**.
4. In the left list click **Tenant settings**.
5. Use the search box to find a setting by name.

## The settings you will meet most

| Setting (search for this) | What it does |
|---|---|
| Users can create Fabric items | If off, people cannot make lakehouses, notebooks and so on |
| Create workspaces | Who is allowed to make new workspaces |
| Export data | Whether people can download data from reports |
| Publish to web | Makes a report public on the internet. Keep this OFF unless you really need it |
| Allow service principals to use Fabric APIs | Lets automation (scripts) call Fabric |
| Capacity settings | Which people can use which capacity |

Each setting can be **on for everyone** or **on only for some security groups**. Using groups is better. Start small, then open it up.

## Good habits for a new company

1. Turn on Fabric only for a **pilot group** first.
2. Keep **Publish to web** off.
3. Put your data engineers in a security group, and allow service principals for that group only.
4. Write down every change you make, with the date and the reason.

> Warning: a tenant setting can take up to about 15 minutes to reach everyone. Do not panic if it does not work at once.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Tenant | Your whole company account in Microsoft. |
| Security group | A named list of people you can give rights to in one go. |
| Service principal | An identity for a script or app, not a person. |
| Admin portal | The page where admins change tenant settings. |

## Check yourself

Try to answer first. Then open the answer.

??? Where do you change tenant settings?
Gear icon, then Admin portal, then Tenant settings.
???

??? Why use security groups for a setting?
So only the right people get a feature, and you can add or remove people easily.
???

??? Which setting should usually stay off?
Publish to web, because it makes reports public on the internet.
???
