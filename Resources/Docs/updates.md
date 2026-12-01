---
title: Updates
summary: Mochi Squad updates itself. You can also check for a new version by hand.
app: 0.3.2
---

## Automatic updates

The app looks for a new version at launch and then every hour. When one is out, a round button with a **1** appears in the icon bar, above the plan gauge. Click it: *A new update is here* shows the version and what is new in it, and says how many tasks are running if the restart would interrupt them. **Yes, update** downloads and installs it, and Mochi Squad restarts. **No** closes the window; the button stays, so the update is one click away whenever you want it. Updates come through [Sparkle](https://sparkle-project.org) from the project's latest GitHub release. A new version is installed only if it carries the project's signature.

Updates only work when the app is in the Applications folder. Started from the disk image or from Downloads, it offers to move itself there: see [Move to Applications](install.md#move-to-applications).

## Check by hand

Choose **Mochi Squad › Check for Updates…** in the menu bar. The item is right below **About Mochi Squad**.

## What changed

Choose **Help › What's new?** in the icon bar. It shows the current version and its changes; **Earlier versions** unfolds the older ones. The full list is in the [changelog](changelog.md).

> [!NOTE]
> A copy you built from source never looks for updates. Pull and run `./setup.sh` again instead.
