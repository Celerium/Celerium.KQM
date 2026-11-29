---
title: Contributing
parent: Home
nav_order: 3
---

[Source Contributing Guide](https://github.com/Celerium/Celerium.KQM/blob/main/.github/CONTRIBUTING.md)

---

# How to contribute to this module

## **Did you find a bug?**

* **Ensure the bug was not already reported** by searching on GitHub under [Issues](https://github.com/Celerium/Celerium.KQM/issues).

* If you're unable to find an open issue addressing the problem, [open a new one](https://github.com/Celerium/Celerium.KQM/issues/new). Be sure to include a **title and clear description**, as much relevant information as possible, and a **code sample** or an **executable test case** demonstrating the expected behavior that is not occurring.

## **Did you write a patch that fixes a bug?**

* Open a new GitHub pull request (PR) with the patch.

* Ensure the PR description clearly describes the problem and solution. Include the relevant issue number if applicable.

## **Do you intend to add a new feature or change an existing one?**

* Suggest your change by creating a GitHub issue tagged with "Enhancement"

* Create a branch and start working on your new feature, following feedback from the community.

* Once the new feature is ready, submit a pull request. If the feature is accepted and has passed all CI testing, the pull request will be approved.

## **Guidelines for changes**

* All parameters and variables use **PascalCase**, such as `$ApiKey` & `-PageSize`.

* The public `Get-KQM*` functions are generated from the KQM OpenAPI spec (`docs/KQM-v1.json`) by `build/New-PublicFunctions.ps1`. Do not edit them by hand, change the generator or the spec instead. Use `build/Get-KQMSpec.ps1` to download the latest spec & `build/Compare-KQMSpec.ps1` to see what changed.

* The KQM API is read-only. The module only has `Get-` functions, and any function the generator creates for another method must support `-WhatIf` & `-Confirm`.

* Run the unit tests with `build/Invoke-PesterTests.ps1`. GitHub Actions runs them on Windows PowerShell 5.1 and PowerShell 7 on Windows, Linux, & macOS, so make sure your change works on all of them.

* Live tests make real requests to KQM and need the `KQM_API_KEY` environment variable. Never commit an API key.

Thanks! :heart:

---

> Based off of the Ruby on Rails project [contribution guide](https://github.com/rails/rails/blob/master/CONTRIBUTING.md).
