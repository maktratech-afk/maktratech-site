---
title: Set up your PC for the streaming labs
tag: Project
date: 2026-12-07
summary: Install Docker Desktop, Python 3.15, VS Code and DBeaver and check each one.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- A Windows laptop. Check in Step 1 that it is 64-bit and which processor type it has
- Admin rights to install programs
- A stable internet connection (Docker is a large download)

## What you install

Four programs. Kafka and PostgreSQL are **not** installed on Windows: they run inside Docker, and each project starts them with one command.

| Step | What you do | You end up with |
|---|---|---|
| 1 | Check your PC | Know which Docker installer to download |
| 2 | Install Docker Desktop | Docker running |
| 3 | Install Python 3.15 | `py -3.15 working in PowerShell` |
| 4 | Install VS Code | VS Code with the Python extension |
| 5 | Install DBeaver | A viewer for the database |

No accounts are needed. If an installer offers to sign you in, skip it.

When the checkpoint at the end passes, go on to the runbook of the project you are doing.

## Step 1: Check your PC

Docker has two Windows installers. The wrong one gives an error, so check first.

1. Press **Windows key + R**, type msinfo32, press Enter.
2. Look at **System Type**.

| System Type says | In Step 2, download |
|---|---|
| `x64-based PC` | Docker Desktop for Windows AMD64 (most laptops) |
| `ARM64-based PC` | Docker Desktop for Windows ARM64 |

3. Check **OS Name** says Windows 10 or Windows 11.

![Illustration of the System Information window. Your values will differ](img/x2_environmen-1.png)

## Step 2: Install Docker Desktop

1. Go to **docs.docker.com/desktop/install/windows-install/** and download the installer that matches Step 1.
2. Run it. On the Configuration screen keep these settings: **Per-user installation**, **WSL 2**, **Add shortcut to desktop**. Leave Allow Windows Containers unticked. Select **OK**.

![The Docker installer. Keep these settings](img/x2_environmen-2.png)

3. **Restart** the computer when it asks.
4. Open **Docker Desktop** from the desktop shortcut. Accept the agreement. **Skip** the sign-in.
5. Wait until it says **Engine running**. The first time takes a minute or two.
6. Open **PowerShell** (press the Windows key, type PowerShell, press Enter) and run:

```text
docker run hello-world
```

![Check: Hello from Docker! means Docker works](img/x2_environmen-3.png)

## Step 3: Install Python 3.15

Python is installed in two parts: first the **Python install manager**, then Python 3.15 with one command.

1. Go to **python.org/downloads** and download the **Python install manager**. (It is also in the Microsoft Store: search for Python install manager.)
2. Double-click the downloaded file and select **Install**.
3. Open a **new** PowerShell window (Windows key, type PowerShell, Enter) and run:

```text
py install 3.15
```

4. If it asks whether to add a folder to PATH, answer **yes**.
5. Check it:

```text
py -3.15 --version
```

**Check:** it prints Python 3.15 followed by more digits.

**From now on:** always type py -3.15 instead of python. A laptop can have several Pythons, and plain python may run an older one. py -3.15 always runs 3.15.

## Step 4: Install VS Code

1. Go to **code.visualstudio.com** and select **Download for Windows**.
2. Run the installer with the defaults. Make sure **Add to PATH** is ticked.
3. Open VS Code. Select the **Extensions** icon in the left bar (four squares). Search **Python** and install the one from **Microsoft**.

**Check:** in a new PowerShell window, code --version prints a version number.

## Step 5: Install DBeaver

1. Go to **dbeaver.io/download**. Under **Community Edition**, select **Windows (installer)**.
2. Run the installer with the defaults.
3. Open DBeaver. Close any welcome window or tip.

**Check:** DBeaver opens with a **Database Navigator** panel on the left. You connect it to the database later, in the project runbook.

**Checkpoint.** Open a new PowerShell window and run these four. Each must print a version:

```text
docker --version
docker compose version
py -3.15 --version
code --version
```

![All four programs installed](img/x2_environmen-4.png)

## Your environment is ready

| Check | You should see |
|---|---|
| `docker run hello-world` | Hello from Docker! |
| `py -3.15 --version` | Python 3.15 |
| `code --version` | A version number |
| DBeaver | Opens without an error |

All four pass? The environment is complete. **Next:** open the runbook for your project. Both projects start from there.

### If something goes wrong

| Problem | Cause | Fix |
|---|---|---|
| This app can’t run on your PC (picture below) | The wrong Docker installer | Check System Type in Step 1, download the other installer |
| `docker is not recognized` | Docker Desktop is not running | Open it, wait for Engine running, or restart the PC |
| `failed to connect to the docker API` | Docker Desktop is installed but not started | Open Docker Desktop and wait until it says Engine running |
| Docker says WSL needs updating | Windows Subsystem for Linux is out of date | Run wsl --update, then restart Docker Desktop |
| Docker says virtualization is disabled | Switched off in the BIOS | Enable it in the BIOS. Search your laptop model plus "enable virtualization" |
| `py is not recognized` | The Python install manager is not installed, or this window was opened before it was | Install it from python.org/downloads, then open a new PowerShell |
| `py install gives an error, or tries to open a file called install` | An older Python launcher is in the way | Run pymanager install 3.15 instead |
| `code is not recognized` | VS Code was installed without Add to PATH | Run the VS Code installer again and tick Add to PATH |

![The error shown by the wrong Docker installer](img/x2_environmen-5.png)
## Check yourself

Try to answer each question before you open it.

??? Why do all commands start with py -3.15?
A laptop can have several Pythons. py -3.15 always runs 3.15, while plain python may run an older one and fail with confusing errors.
???

??? What does Docker give this lab?
Kafka and PostgreSQL run in containers, so you install nothing for them, version problems disappear and everything can be removed cleanly afterwards.
???
