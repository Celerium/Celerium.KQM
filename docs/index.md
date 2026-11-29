---
Module Name: Celerium.KQM
online version: https://github.com/Celerium/Celerium.KQM
title: Home
has_children: true
layout: default
nav_order: 1
---

<h1 align="center">
  <br>
  <a href="https://help.quotemanager.kaseya.com/"><img src="https://raw.githubusercontent.com/Celerium/Celerium.KQM/refs/heads/main/.github/images/PoSHGallery_Celerium.KQM.png" alt="Celerium.KQM" width="200"></a>
  <br>
  Celerium.KQM
  <br>
</h1>

[![CI][CI-shield]][CI-url]
[![GitHub_Pages][GitHub_Pages-shield]][GitHub_Pages-url]

[![PoshGallery_Version][PoshGallery_Version-shield]][PoshGallery_Version-url]
[![PoshGallery_Platforms][PoshGallery_Platforms-shield]][PoshGallery_Platforms-url]
[![PoshGallery_Downloads][PoshGallery_Downloads-shield]][PoshGallery_Downloads-url]
[![codeSize][codeSize-shield]][codeSize-url]

[![Contributors][contributors-shield]][contributors-url]
[![Forks][forks-shield]][forks-url]
[![Stargazers][stars-shield]][stars-url]
[![Issues][issues-shield]][issues-url]

[![GitHub_License][GitHub_License-shield]][GitHub_License-url]

<a name="readme-top"></a>

<!-- PROJECT LOGO -->
<br />
<div align="center">
  <a href="https://help.quotemanager.kaseya.com/">
    <img src="https://raw.githubusercontent.com/Celerium/Celerium.KQM/refs/heads/main/.github/images/PoSHGitHub_Celerium.KQM.png" alt="Logo">
  </a>

  <p align="center">
    <a href="https://www.powershellgallery.com/packages/Celerium.KQM" target="_blank">PowerShell Gallery</a>
    ·
    <a href="https://github.com/Celerium/Celerium.KQM/issues/new/choose" target="_blank">Report Bug</a>
    ·
    <a href="https://github.com/Celerium/Celerium.KQM/issues/new/choose" target="_blank">Request Feature</a>
  </p>
</div>

---

## About The Project

The [Celerium.KQM](https://www.powershellgallery.com/packages/Celerium.KQM) PowerShell wrapper offers a way to read data from the Kaseya Quote Manager (KQM) REST API (v1). This module serves to abstract away the details of interacting with KQM's API endpoints in such a way that is consistent with PowerShell nomenclature. This gives system administrators and PowerShell developers a convenient and familiar way of using KQM's API to create documentation scripts, automation, and integrations.

- :book: **Celerium.KQM** project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.KQM/)
- :book: KQM's REST API documentation is hosted at [api.kaseyaquotemanager.com](https://api.kaseyaquotemanager.com/docs/index.html) & in the [Kaseya Quote Manager help center](https://help.quotemanager.kaseya.com/help/Content/2-integrate/api.htm)

The functions are generated from the KQM OpenAPI spec ([KQM-v1.json](https://github.com/Celerium/Celerium.KQM/blob/main/docs/KQM-v1.json), also available online at <https://api.kaseyaquotemanager.com/docs/v1/swagger.json> & <https://api.dattocommerce.com/docs/v1/swagger.json>) and every endpoint is tracked in the [endpoints.csv](https://github.com/Celerium/Celerium.KQM/blob/main/docs/endpoints.csv) file.

:information_source: **The KQM API is read-only.** It only offers `GET` endpoints, so this module can not create, change, or delete anything in KQM.

In order to maintain PowerShell best practices, only approved verbs are used and PowerShell's `verb-noun` nomenclature is respected. Each noun is prefixed with `KQM` in an attempt to prevent naming problems.

- GET -> `Get-`
- POST -> `New-`
- PUT\PATCH -> `Set-`
- DELETE -> `Remove-`

Only the `Get-` functions exist today because the API only has `GET` endpoints. The function generator already supports the other methods in case KQM adds them one day. Any generated function that changes data would support `-WhatIf` & `-Confirm`.

For example, one might access the `/v1/customer` endpoint by running the following PowerShell command with the appropriate parameters:

```posh
Get-KQMCustomer -PageSize 10
```

- There is one function per resource, such as `Get-KQMCustomer` for `/v1/customer` & `/v1/customer/{id}`
- An endpoint & its by-id endpoint are **one function** that uses the parameter sets `List` *(default)* & `ById`. `Get-KQMCustomer` lists customers & `Get-KQMCustomer -Id 123` gets one customer
- Parameter names are PascalCase, such as `-Page`, `-PageSize`, `-ModifiedAfter`, & `-CustomerId`
- Most list endpoints support `-Page` & `-PageSize` (up to 100) and the `-AllResults` switch follows every page for you
- Results are returned as plain objects, the API does not wrap them in an envelope
- The API is limited to **60 requests per minute** & **10,000 requests per day**. When KQM answers with HTTP `429` the module waits and retries automatically, but keep large loops in mind

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Install

This module can be installed directly from the [PowerShell Gallery](https://www.powershellgallery.com/packages/Celerium.KQM) with the following command:

```posh
Install-Module -Name Celerium.KQM
```

- :information_source: This module supports Windows PowerShell 5.1 and PowerShell 7+ on Windows, Linux, & macOS. Every change is tested on all of them by the [CI workflow](https://github.com/Celerium/Celerium.KQM/blob/main/.github/workflows/ci.yml).
- :information_source: If you are running an older version of PowerShell, or if PowerShellGet is unavailable, you can manually download the *main* branch and place the latest version of *Celerium.KQM* from the build folder into the *(default)* `C:\Program Files\WindowsPowerShell\Modules` folder.

**Celerium.KQM** project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.KQM/)

- A full list of functions can be retrieved by running `Get-Command -Module Celerium.KQM`.
- Help info and a list of parameters can be found by running `Get-Help <command name>`, such as:

```posh
Get-Help Get-KQMCustomer
Get-Help Get-KQMCustomer -Full
```

- Use wildcards to find the function for a resource:

```posh
Get-Command -Module Celerium.KQM -Name Get-KQM*Order*
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Initial Setup

After installing this module, you will need to configure your *API key* that is used to talk with the KQM API.

1. Create an API key in the KQM portal via the account menu > *Developer API*

   <br>

2. Run `Add-KQMAPIKey`
   - It will prompt you to enter your API key as a secure string, or use `Add-KQMAPIKey -ApiKey 'your-api-key'`
   - The key is sent in the `apiKey` header of every request
   <br>

3. [**optional**] Run `Add-KQMBaseURI`
   - The base uri defaults to `https://api.kaseyaquotemanager.com` and is set automatically when the module is imported, so this is only needed if you want to use a different uri: `Add-KQMBaseURI -BaseUri 'https://api.kaseyaquotemanager.com'`
   <br>

4. [**optional**] Run `Test-KQMAPIKey`
   - Makes a single GET request to validate the base uri & API key
   <br>

5. [**optional**] Run `Export-KQMModuleSettings`
   - This will create a config file at `%UserProfile%\Celerium.KQM\config.psd1` that holds the *base uri* & *API key* information. Use `-KQMConfigPath` & `-KQMConfigFile` to save it somewhere else.
   - Next time you run `Import-Module -Name Celerium.KQM`, this configuration file will automatically be loaded.
   - :warning: Exporting module settings encrypts your API key in a format that can **only be unencrypted by the user principal** that encrypted the secret. It makes use of .NET DPAPI, which for Windows uses reversible encrypted tied to your user principal. This means that you **cannot copy** your configuration file to another computer or user account and expect it to work.
   - :warning: However in Linux\Unix operating systems the secret keys are more obfuscated than encrypted so it is recommend to use environment variables or a more secure & cross-platform storage method.

**Environment variables** (recommended for CI\CD, automation, Linux, & macOS) are loaded when the module is imported and take precedence over the configuration file. `KQM_API_KEY` is required, `KQM_BASE_URI` is optional:

```posh
$env:KQM_API_KEY  = 'your-api-key'
$env:KQM_BASE_URI = 'https://api.kaseyaquotemanager.com'
Import-Module -Name Celerium.KQM
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Usage

Calling an API endpoint is as simple as running its `Get-KQM*` function. Use the filter parameters of a function (`-CustomerId`, `-QuoteNumber`, `-ModifiedAfter`, ...) to limit what you retrieve and keep the number of requests low.

```posh
# Get the first 10 customers
Get-KQMCustomer -PageSize 10

# Get a single customer by id
Get-KQMCustomer -Id 123

# Get every quote that was modified in the last 7 days, following every page
Get-KQMQuote -ModifiedAfter (Get-Date).AddDays(-7) -AllResults

# Get the contacts & addresses of one customer
Get-KQMContact -CustomerId 123
Get-KQMCustomerAddress -CustomerId 123

# Get the sections & lines of a quote
$Section = Get-KQMQuoteSection -QuoteId 456
Get-KQMQuoteLine -QuoteSectionId $Section[0].id

# The -Id parameter accepts the pipeline by property name
Get-KQMCustomer -PageSize 5 | Get-KQMCustomer | Select-Object -Property id, name, billingCity
Get-KQMCustomer -PageSize 5 | ForEach-Object { Get-KQMContact -CustomerId $_.id }
```

- The full list of endpoints & their functions is tracked in the [endpoints.csv](https://github.com/Celerium/Celerium.KQM/blob/main/docs/endpoints.csv) file and on [Github Pages](https://celerium.github.io/Celerium.KQM/).
- Example scripts can be found in the [examples](https://github.com/Celerium/Celerium.KQM/tree/main/examples) folder of this repository.

### Supported functions

The module has **20** public functions in **6** categories that cover all **39** endpoints in the spec. Every function is a read-only `Get-` function. `Get-KQMProductImage` only has a list endpoint & `Get-KQMCategory` does not page.

|Category      |Functions|Endpoints|Functions                                                                                                                                            |
|--------------|--------:|--------:|-----------------------------------------------------------------------------------------------------------------------------------------------------|
|Catalog       |7        |13       |Get-KQMBrand, Get-KQMCategory, Get-KQMProduct, Get-KQMProductImage, Get-KQMProductSupplier, Get-KQMSupplier, Get-KQMWarehouse                        |
|Customers     |3        |6        |Get-KQMContact, Get-KQMCustomer, Get-KQMCustomerAddress                                                                                              |
|Employees     |1        |2        |Get-KQMEmployee                                                                                                                                      |
|PurchaseOrders|3        |6        |Get-KQMPurchaseOrder, Get-KQMPurchaseOrderCost, Get-KQMPurchaseOrderLine                                                                            |
|Quotes        |3        |6        |Get-KQMQuote, Get-KQMQuoteLine, Get-KQMQuoteSection                                                                                                  |
|SalesOrders   |3        |6        |Get-KQMSalesOrder, Get-KQMSalesOrderLine, Get-KQMSalesOrderPayment                                                                                   |
|**Total**     |**20**   |**39**   |                                                                                                                                                     |

Common parameters of the `List` parameter set *(not every endpoint supports every parameter)*:

|Parameter     |Description                                                                    |
|--------------|-------------------------------------------------------------------------------|
|-Page         |The page number to return                                                      |
|-PageSize     |The number of items per page (maximum 100)                                     |
|-ModifiedAfter|Only return items modified after this `[datetime]`                             |
|-AllResults   |Follows every page automatically                                               |

Endpoint specific filters:

|Function                                           |Filter                         |
|---------------------------------------------------|-------------------------------|
|Get-KQMContact, Get-KQMCustomerAddress             |-CustomerId                    |
|Get-KQMProduct                                     |-ManufacturerPartNumber        |
|Get-KQMProductImage, Get-KQMProductSupplier        |-ProductId                     |
|Get-KQMPurchaseOrder, Get-KQMSalesOrder            |-OrderNumber                   |
|Get-KQMQuote                                       |-QuoteNumber                   |
|Get-KQMPurchaseOrderCost, Get-KQMPurchaseOrderLine |-PurchaseOrderId               |
|Get-KQMSalesOrderLine, Get-KQMSalesOrderPayment    |-SalesOrderId                  |
|Get-KQMQuoteSection                                |-QuoteId                       |
|Get-KQMQuoteLine                                   |-QuoteSectionId                |

The `ById` parameter set only has the mandatory, positional `-Id` parameter, such as `Get-KQMCustomer -Id 123` or `Get-KQMCustomer 123`.

The following table shows a few of the endpoints:

|Category      |EndpointUri                |Method|Function                  |Example                         |
|--------------|---------------------------|------|--------------------------|--------------------------------|
|Customers     |/v1/customer               |GET   |Get-KQMCustomer           |Invoke-CustomerOverviewExample  |
|Customers     |/v1/customer/{id}          |GET   |Get-KQMCustomer (ById)    |                                |
|Customers     |/v1/contact                |GET   |Get-KQMContact            |Invoke-CustomerOverviewExample  |
|Customers     |/v1/customeraddress        |GET   |Get-KQMCustomerAddress    |Invoke-CustomerOverviewExample  |
|Quotes        |/v1/quote                  |GET   |Get-KQMQuote              |Invoke-QuoteSummaryExample      |
|Quotes        |/v1/quotesection           |GET   |Get-KQMQuoteSection       |Invoke-QuoteSummaryExample      |
|Quotes        |/v1/quoteline              |GET   |Get-KQMQuoteLine          |Invoke-QuoteSummaryExample      |
|Catalog       |/v1/product                |GET   |Get-KQMProduct            |Invoke-ProductCatalogExample    |
|Catalog       |/v1/brand                  |GET   |Get-KQMBrand              |Invoke-BrandListExample         |
|Catalog       |/v1/productsupplier        |GET   |Get-KQMProductSupplier    |Invoke-ProductCatalogExample    |
|...           |...                        |...   |...                       |                                |

### Helper functions

|Function                                                              |Description                                                           |
|----------------------------------------------------------------------|----------------------------------------------------------------------|
|Add-KQMAPIKey *(alias Set-KQMAPIKey)*, Get-KQMAPIKey, Remove-KQMAPIKey, Test-KQMAPIKey|Manage & test the API key                             |
|Add-KQMBaseURI *(alias Set-KQMBaseURI)*, Get-KQMBaseURI, Remove-KQMBaseURI|Manage the base uri                                           |
|Export-KQMModuleSettings, Get-KQMModuleSettings, Import-KQMModuleSettings, Remove-KQMModuleSettings|Manage the saved configuration file                  |
|Invoke-KQMRequest, ConvertTo-KQMQueryString, Get-KQMUriParameter      |Used by the public functions to build & send requests                 |

### Development

The module is built from the files in this repository with the scripts in the [build](https://github.com/Celerium/Celerium.KQM/tree/main/build) folder. The same steps are run by the GitHub Actions workflows in [.github/workflows](https://github.com/Celerium/Celerium.KQM/tree/main/.github/workflows). Unit tests run on Windows PowerShell 5.1 and PowerShell 7 on Windows, Linux, & macOS.

All parameters & variables in this repository use PascalCase.

|Script                      |Description                                                                                                       |
|----------------------------|------------------------------------------------------------------------------------------------------------------|
|Install-Prerequisites.ps1   |Installs the latest ModuleBuilder, Pester, Microsoft.PowerShell.PlatyPS, & PSScriptAnalyzer                       |
|New-PublicFunctions.ps1     |Regenerates every public function, the manifest export lists, & `docs/endpoints.csv` from `docs/KQM-v1.json`      |
|Get-KQMSpec.ps1             |Downloads the latest online spec to `docs/{product}-{version}.json`, such as `docs/KQM-v1.json` (a changed spec is first copied to `build/Archive`)|
|Compare-KQMSpec.ps1         |Compares the local `docs/KQM-v1.json` with the online version & reports the differences (`-FailOnDifference` returns exit code 1)|
|Invoke-ModuleBuild.ps1      |Builds the module into `build/Celerium.KQM/<version>` (manifest, one .psm1 file, & the OpenAPI spec)             |
|Invoke-PesterTests.ps1      |Runs the Pester tests against the source or built module                                                          |
|Invoke-HelpContent.ps1      |Regenerates the GitHub pages documentation in `docs`                                                              |
|Publish-CeleriumModule.ps1  |Publishes the built module to the PowerShell Gallery                                                              |

```posh
./build/Install-Prerequisites.ps1
./build/Invoke-ModuleBuild.ps1 -Version 1.1.0
./build/Invoke-PesterTests.ps1 -Version 1.1.0 -BuildTarget built
```

**Generator notes:** `New-PublicFunctions.ps1` never deletes anything, public function files that are no longer generated are moved to `build/Archive/<date>` (ignored by git). The output is identical on every run & platform (ordinal sorting, LF line endings, UTF-8 without BOM), the CI workflow fails when the committed files differ from the generated files.

**Changes in 1.1.0:** no breaking changes to the module. The spec scripts were renamed to `build/Get-KQMSpec.ps1` & `build/Compare-KQMSpec.ps1` (previously `Get-KQMApiSpec.ps1` & `Compare-KQMApiSpec.ps1`) to match the other Celerium modules, the documentation is built with Microsoft.PowerShell.PlatyPS, & the built module includes the OpenAPI spec.

**Keeping the spec current:** the [api-spec workflow](https://github.com/Celerium/Celerium.KQM/blob/main/.github/workflows/api-spec.yml) checks every week that `docs/KQM-v1.json` still matches the online spec and opens or refreshes an issue or pull request when it does not. To update by hand:

```posh
# See what changed
./build/Compare-KQMSpec.ps1

# Download the latest spec & regenerate the public functions, manifest, & endpoints.csv
./build/Get-KQMSpec.ps1
./build/New-PublicFunctions.ps1
```

**Live tests** make real, read-only GET requests against your KQM account. They are excluded unless the `KQM_API_KEY` environment variable is set and the `Live` tag is included. The live tests make at most 15 requests, spaced 500 ms apart, and only check the shape of the data:

```posh
$env:KQM_API_KEY = 'your-api-key'
./build/Invoke-PesterTests.ps1 -Version 1.1.0 -IncludeTag Live -ExcludeTag Online
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

## Contributing

Contributions are what makes the open-source community such an amazing place to learn, inspire, and create. Any contributions you make are **greatly appreciated**.

If you have a suggestion that would make this better, please fork the repo and create a pull request. You can also simply open an issue with the tag "enhancement".
Don't forget to give the project a star! Thanks again!

See the [CONTRIBUTING](https://github.com/Celerium/Celerium.KQM/blob/main/.github/CONTRIBUTING.md) guide for more information about contributing.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## License

Distributed under the MIT license. See [LICENSE](https://github.com/Celerium/Celerium.KQM/blob/main/LICENSE) for more information.

[![GitHub_License][GitHub_License-shield]][GitHub_License-url]

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- MARKDOWN LINKS & IMAGES -->
<!-- https://www.markdownguide.org/basic-syntax/#reference-style-links -->

[CI-shield]:                        https://img.shields.io/github/actions/workflow/status/Celerium/Celerium.KQM/ci.yml?style=for-the-badge&label=CI
[CI-url]:                           https://github.com/Celerium/Celerium.KQM/actions/workflows/ci.yml

[GitHub_Pages-shield]:              https://img.shields.io/github/actions/workflow/status/celerium/Celerium.KQM/pages%2Fpages-build-deployment?style=for-the-badge&label=GitHub%20Pages
[GitHub_Pages-url]:                 https://github.com/Celerium/Celerium.KQM/actions/workflows/pages/pages-build-deployment

[GitHub_License-shield]:            https://img.shields.io/github/license/celerium/Celerium.KQM?style=for-the-badge
[GitHub_License-url]:               https://github.com/Celerium/Celerium.KQM/blob/main/LICENSE

[PoshGallery_Version-shield]:       https://img.shields.io/powershellgallery/v/Celerium.KQM?include_prereleases&style=for-the-badge
[PoshGallery_Version-url]:          https://www.powershellgallery.com/packages/Celerium.KQM

[PoshGallery_Platforms-shield]:     https://img.shields.io/powershellgallery/p/Celerium.KQM?style=for-the-badge
[PoshGallery_Platforms-url]:        https://www.powershellgallery.com/packages/Celerium.KQM

[PoshGallery_Downloads-shield]:     https://img.shields.io/powershellgallery/dt/Celerium.KQM?style=for-the-badge
[PoshGallery_Downloads-url]:        https://www.powershellgallery.com/packages/Celerium.KQM

[codeSize-shield]:                  https://img.shields.io/github/repo-size/celerium/Celerium.KQM?style=for-the-badge
[codeSize-url]:                     https://github.com/Celerium/Celerium.KQM

[contributors-shield]:              https://img.shields.io/github/contributors/celerium/Celerium.KQM?style=for-the-badge
[contributors-url]:                 https://github.com/Celerium/Celerium.KQM/graphs/contributors

[forks-shield]:                     https://img.shields.io/github/forks/celerium/Celerium.KQM?style=for-the-badge
[forks-url]:                        https://github.com/Celerium/Celerium.KQM/network/members

[stars-shield]:                     https://img.shields.io/github/stars/celerium/Celerium.KQM?style=for-the-badge
[stars-url]:                        https://github.com/Celerium/Celerium.KQM/stargazers

[issues-shield]:                    https://img.shields.io/github/issues/Celerium/Celerium.KQM?style=for-the-badge
[issues-url]:                       https://github.com/Celerium/Celerium.KQM/issues
