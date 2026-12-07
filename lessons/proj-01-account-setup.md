---
title: Get a Fabric account and free trial with a Gmail-based Azure account
tag: Project
date: 2026-12-07
summary: Create a work account in your own tenant, assign the admin role, start the 60-day trial and create the workspace.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- A personal email address (Gmail, Outlook or similar)
- An Azure account created with that email (options in section 3.1 below)
- A phone for verification codes
- Edge or Chrome, using an InPrivate or Incognito window

## 1. Objective

Set up a working Microsoft Fabric environment without a company email address. By the end of this lab you will have:

- A work account (...@<tenant>.onmicrosoft.com) created in your own Microsoft Entra ID tenant
- The Global Administrator role assigned to that account
- An active Fabric free trial (60 days)
- A Fabric workspace ws-fabric-lab running on the trial capacity

## 2. Why a Gmail address cannot be used directly

### 2.1 Two kinds of Microsoft identity

Microsoft has two separate identity systems. Fabric only accepts one of them.

|  | Personal account | Work or school account |
|---|---|---|
| Also called | Microsoft account (MSA), consumer account | Microsoft Entra ID account, organisational account |
| Examples | name@gmail.com, name@outlook.com, name@yahoo.com | name@company.com, name@<tenant>.onmicrosoft.com |
| Belongs to | The individual | An organisation (a tenant in Microsoft Entra ID) |
| Managed by | The person | The organisation’s administrators |
| Used for | Outlook.com, Xbox, OneDrive personal, Azure sign-up | Microsoft 365, Power BI service, Microsoft Fabric, Azure resources |
| Accepted by Fabric | No | Yes |

### 2.2 Fabric is an organisational service

Everything in Fabric belongs to an organisation, not to a person:

- **Tenant:** Fabric runs inside a Microsoft Entra ID tenant. OneLake, the admin portal, and tenant settings exist once per tenant.
- **Licences:** the Fabric (Free) licence, Power BI Pro, and trial capacity are assigned by the tenant to its users.
- **Capacity:** compute (trial or F SKU) is owned by the tenant and assigned to workspaces.
- **Security:** workspace roles, sharing, sensitivity labels, and audit logs depend on users and groups in the tenant.
- **Administration:** a Fabric administrator controls tenant settings for all users in that organisation.

A Gmail account has no tenant behind it, so there is no organisation to own the capacity, assign the licence, or apply governance. For this reason the Fabric sign-up page rejects public email domains such as gmail.com, yahoo.com, and outlook.com and asks for a work or school address.

### 2.3 What happened when you signed up for Azure with Gmail

When an Azure account is created with a Gmail address, Azure automatically creates a new Entra ID tenant in the background (shown as **Default Directory**). Its domain is built from the Gmail address:

| Item | Example value |
|---|---|
| Gmail used for Azure sign-up | yourname@gmail.com |
| Tenant created by Azure | Default Directory |
| Tenant primary domain | yournamegmail.onmicrosoft.com |
| How the Gmail account appears in the tenant | yourname_gmail.com#EXT#@yournamegmail.onmicrosoft.com (User type: Member, Identity: MicrosoftAccount) |

The Gmail account owns the tenant, but it signs in as a personal Microsoft account (note the #EXT# in its name). Fabric checks the identity type, not the role, so it still rejects this login.

A user created directly inside the tenant (for example fabricadmin@yournamegmail.onmicrosoft.com) is a true Entra ID work account. Fabric accepts it. This is the method Microsoft documents for starting a Fabric trial with a personal email.

### 2.4 Why the admin role was needed

After creating the new user, the first sign-in to Fabric returned this message:

**Message:** “Your organization doesn’t currently allow its users to purchase Microsoft Fabric free. Contact your IT admin for more information.”

Tenants created through Azure sign-up usually have **self-service sign-up** turned off. A normal user cannot give themselves the free Fabric licence. Assigning the **Global Administrator** role to the new user allowed it to accept the free licence and start the trial. Since you own this tenant, you are the IT admin.

## 3. Prerequisites

| Requirement | Details |
|---|---|
| Azure account | Created with a personal email; you can sign in to portal.azure.com |
| Role on the tenant | You are the account owner (default for the person who signed up) |
| Browser | Microsoft Edge or Google Chrome with InPrivate / Incognito mode |
| Phone | For the verification code and (optional) Microsoft Authenticator |

### 3.1 Azure account options

Fabric needs a work account, and the work account is created inside an Azure (Entra ID) tenant. Choose one of the options below to get the Azure account.

| Option | Card needed? | Notes |
|---|---|---|
| Existing Azure account (personal email) | No | Use it directly; continue with Step 1 |
| New Azure free account (Gmail or other personal email) | Yes, at Azure sign-up | Card and phone are used for identity verification; no charge unless the subscription is upgraded to pay-as-you-go |
| Azure for Students | No | Sign up with a valid college or university email |
| Company or college work account | No | Works only if the organisation allows Fabric; Steps 1–3 are not needed |
| Gmail directly on Fabric | Not possible | Fabric does not accept personal email addresses |

> Note: The steps in this lab (creating the Entra ID user, assigning the role, and activating the Fabric trial) do not require a card. A card is only needed if a new Azure free account has to be created first.

## 4. Lab steps

Step 1: Find your tenant domain

1. Sign in to **https://portal.azure.com** with the Gmail account used for Azure.
2. In the top search bar, type **Microsoft Entra ID** and open it.
3. On the **Overview** page, find **Primary domain**.
4. Copy it to Notepad. Example: yournamegmail.onmicrosoft.com

Step 2: Create a work account in Entra ID

1. In Microsoft Entra ID, select **Users** from the left menu.
2. Select **+ New user** → **Create new user**.
3. On the **Basics** tab, enter:

| Field | Value |
|---|---|
| User principal name | fabricadmin @ yournamegmail.onmicrosoft.com |
| Mail nickname | Keep the default (Derive from user principal name) |
| Display name | Fabric Admin |
| Password | Tick **Auto-generate password** and copy the password to Notepad |
| Account enabled | Ticked |

4. Open the **Properties** tab and set **Usage location** to your country.
5. Select **Review + create** → **Create**.
6. Open **Users** and confirm Fabric Admin is listed. Copy the full user principal name to Notepad, for example fabricadmin@yournamegmail.onmicrosoft.com.

> Note: Usage location is required for a licence to be assigned to the user. If it is left blank, the free Fabric licence can fail to apply.

Step 3: Assign the Global Administrator role

1. In **Microsoft Entra ID** → **Users**, select **Fabric Admin**.
2. In the left menu of the user, select **Assigned roles**.
3. Select **+ Add assignments**.
4. Search for **Global Administrator**, tick it, and select **Add** (or **Next** → **Assign**, depending on the screen).
5. Refresh the page and confirm **Global Administrator** appears under Assigned roles.

> Note: Global Administrator has full control of the tenant. It is used here because this is a personal lab tenant with a single user. In a company tenant, Fabric access is granted by the IT team, and users do not receive this role.

Step 4: Sign in to Fabric with the new account

1. Open a new **InPrivate** (Edge) or **Incognito** (Chrome) window. This keeps the Gmail session out of the Fabric sign-in.
2. Go to **https://app.fabric.microsoft.com**.
3. Enter the user principal name from Step 2 → **Next**.
4. Enter the auto-generated password → **Sign in**.
5. When asked to **Update your password**, enter the current password once and a new password twice. Save the new password.
6. If asked for more information, set up **Microsoft Authenticator** or the phone option as prompted.
7. If a sign-up page appears, enter your country and phone number and select **Get started**.
8. The Fabric home page opens.

Step 5: Activate the Fabric free trial

1. Select the **profile picture** (account manager) in the top-right corner.
2. Select **Free trial** (it may also appear as **Start trial**).
3. Choose the **capacity region** closest to you and select **Activate**.
4. Select the profile picture again and confirm it shows **Trial status: 60 days left**.

| Trial detail | Value |
|---|---|
| Duration | 60 days |
| Cost | Free; the Fabric trial itself does not ask for a card |
| Includes | Trial capacity for all Fabric workloads (Lakehouse, Warehouse, Data Factory, Notebooks, Real-Time Intelligence, Power BI) |
| After 60 days | The trial ends; items stay visible but the workspace must be moved to a paid capacity to keep working |

Step 6: Create the project workspace

1. In the left menu, select **Workspaces** → **+ New workspace**.
2. Name: ws-fabric-lab
3. Description: Fabric training workspace
4. Expand **Advanced** and set **License mode** to **Trial** (may appear as **Fabric Trial**).
5. Select **Apply**.
6. The workspace opens. A diamond icon next to the workspace name shows it is running on capacity.

Step 7: Verify the setup

| Check | Where | Expected result |
|---|---|---|
| Signed in as work account | Profile picture | fabricadmin@...onmicrosoft.com |
| Trial active | Profile picture | Trial status: 60 days left |
| Workspace on trial capacity | Workspace settings → License info | Trial |
| Fabric items available | Workspace → **+ New item** | Lakehouse, Warehouse, Notebook, Data pipeline listed |
| Admin access | Settings (gear icon) → **Admin portal** | Admin portal opens |

## 5. Troubleshooting

| Message or symptom | Cause | Fix |
|---|---|---|
| “You entered a personal email address. Please enter your work or school email address.” | Signed in with Gmail or another personal account | Sign in with the ...onmicrosoft.com user created in Step 2 |
| “Your organization doesn’t currently allow its users to purchase Microsoft Fabric free.” | Self-service sign-up is off in the tenant | Complete Step 3 (Global Administrator), close the window, and sign in again in a new Incognito window |
| Fabric signs in with the Gmail account automatically | Existing browser session | Use an InPrivate / Incognito window |
| “Free trial” option not visible or greyed out | Trial already used by this user, or region/tenant restriction | Sign out and in again; try another region; confirm the role from Step 3 is assigned |
| “Sorry, we are unable to start trial at this time” | Temporary service issue or a restriction on very new tenants | Retry after some time; use an existing Azure tenant rather than a brand new one |
| Lakehouse cannot be created | Workspace is not on trial capacity | Workspace settings → License info → set **Trial** → Apply |
| Password not accepted at first sign-in | Copied with extra spaces | Reset the password in Entra ID → Users → Fabric Admin → **Reset password** |

## 6. Optional: enable self-service sign-up instead of the admin role

Self-service sign-up can also be enabled for the whole tenant with Azure Cloud Shell. After this, users in the tenant can take the free Fabric licence themselves without the Global Administrator role.

1. Sign in to **portal.azure.com** with the tenant owner account.
2. Select the **Cloud Shell** icon (**>_**) in the top bar → **PowerShell** → **No storage account required** → select your subscription → **Apply**.
3. Run the commands below one at a time. For the first command, open the link shown, enter the code, sign in, and select **Accept**.

Connect-MgGraph -Scopes "Policy.ReadWrite.Authorization" -UseDeviceCode

Update-MgPolicyAuthorizationPolicy -AllowedToSignUpEmailBasedSubscriptions:$true

(Get-MgPolicyAuthorizationPolicy).AllowedToSignUpEmailBasedSubscriptions

4. The last command returns **True**.
5. Wait 5–10 minutes, then sign in to Fabric in a new Incognito window.

## 7. Account details to record

| Item | Your value |
|---|---|
| Gmail used for Azure |  |
| Tenant primary domain |  |
| Fabric user principal name |  |
| Fabric capacity region |  |
| Trial start date |  |
| Workspace name | ws-fabric-lab |

**Security:** Store passwords in a password manager, not in shared documents. Do not share the Global Administrator account with anyone.

## 8. Summary

| Step | What was done | Why |
|---|---|---|
| 1 | Found the tenant domain | The Azure Gmail sign-up created a tenant automatically |
| 2 | Created fabricadmin@...onmicrosoft.com | Fabric accepts only work or school accounts |
| 3 | Assigned Global Administrator | Self-service sign-up was blocked in the tenant |
| 4 | Signed in to Fabric in Incognito | Keeps the personal Gmail session separate |
| 5 | Activated the free trial | Provides 60 days of Fabric capacity at no cost |
| 6 | Created ws-fabric-lab on Trial | Workspace for the Fabric labs |

Reference

Microsoft Learn: Start a Microsoft Fabric free trial with your personal email – learn.microsoft.com/fabric/fundamentals/free-trial-account-personal-email
