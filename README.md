# Extract a storage capability with a small contract

Compare one environment-parameterized flat template with a module version. The resources stay the same; responsibility becomes explicit. Northstar Notes is fictional.

Companion material for [Scale Bicep With Modules Without Building a Monolith](https://medium.com/@benceroth/scaling-infrastructure-with-bicep-modules-bb7dc9f9ccf6). Both the flat baseline and completed refactor are already supplied. Compare them and run the offline checks before trying an optional Azure deployment.

## Start here: compare the declarations

Requires Azure CLI, Bicep 0.45.15 and PowerShell 7. Install the compiler with `az bicep install --version v0.45.15`. No Azure login is needed. From this repository root:

```powershell
./tests/what-if-equivalence.ps1
```

Expect six passed checks. Inspect [the baseline](01-flat-baseline/main.bicep), then [the parent](02-extracted/main.bicep) and [module](02-extracted/modules/storage.bicep).

The top-level caller selects an environment. The parent selects its SKU. The module owns fixed transport policy, naming, tags and 30-day retention, and returns two outputs. Explain what this boundary buys despite adding lines.

**Next:** `./break-it/run.ps1` catches invalid input, an exposed policy setting, an unmigrated caller and silent retention drift. Registry publishing and compatibility tooling are optional deeper exercises.

The offline comparison resolves the expression forms in this sample. It is not a general ARM evaluator or a live what-if. Contract classification covers names, types, required inputs and allowed-value changes; defaults, other schema constraints and resource behavior still need human review.

[Read the article](https://medium.com/@benceroth/scaling-infrastructure-with-bicep-modules-bb7dc9f9ccf6) · [Boundary checklist](docs/boundary-checklist.md)

## See the design

![Three environment callers converge on one storage module. The parent maps dev/test to LRS and prod to ZRS; two inputs cross the module boundary and two stable outputs return.](docs/visuals/module-contract.png)

*The three callers share policy without sharing one deployment. The SKU mapping stays in the parent.*

Editable diagrams: [module contract](docs/visuals/module-contract.svg).

<details>
<summary>Reference, additional experiments and validation</summary>

## Run it in a few minutes (no Azure login, no cost)

Requires Azure CLI and PowerShell 7 (Windows PowerShell 5.1 also works). Install Bicep with
`az bicep install --version (Get-Content .bicep-version)`.

```powershell
./tests/validate-all.ps1          # build + lint every template; fails on any warning
./tests/contract-tests.ps1        # contract, owned settings, bad inputs rejected, v1 -> v2
./tests/what-if-equivalence.ps1   # 01 and 02 deploy identical resources (offline)
./tests/contract-diff.ps1 -Old 05-breaking-change/storage-v1.bicep -New 05-breaking-change/storage-v2.bicep
./break-it/run.ps1                # four deliberate failures, each caught as documented
```

CI (`.github/workflows/validate.yml`) runs the first four commands; `validate-all.ps1` also runs `break-it/run.ps1` and checks that the committed reports in [`evidence/`](./evidence/) are current.

## The tags are the steps

The history builds the refactor one commit per step. The story no longer numbers these steps, but follows the same order. Browse a step at `tree/step-N` or compare two:

| Tag | Step | What it adds |
|---|---|---|
| [`step-1`](https://github.com/benceroth/lesson-bicep-modules/tree/step-1) | 1. Define the boundary | The flat baseline and the [boundary checklist](./docs/boundary-checklist.md) |
| [`step-2`](https://github.com/benceroth/lesson-bicep-modules/tree/step-2) | 2. Define the contract | The [contract template](./docs/contract-template.md) and the contract-diff tool |
| [`step-3`](https://github.com/benceroth/lesson-bicep-modules/tree/step-3) | 3. Implement the module | `02-extracted/modules/storage.bicep` |
| [`step-4`](https://github.com/benceroth/lesson-bicep-modules/tree/step-4) | 4. Wire the parent | `02-extracted/main.bicep` and the parameter files |
| [`step-5`](https://github.com/benceroth/lesson-bicep-modules/tree/step-5) | 5. Preview and deploy | The offline equivalence test |

The before/after of the refactor is [`step-1...step-4`](https://github.com/benceroth/lesson-bicep-modules/compare/step-1...step-4). The tags are snapshots and predate later fixes on `main`. Later commits add the examples, evidence and failure scenarios on `main`.

## The folders

| Folder | What it is |
|---|---|
| [`01-flat-baseline`](./01-flat-baseline/main.bicep) | The "before": one flat file |
| [`02-extracted`](./02-extracted/) | The post's end state: `main.bicep`, `modules/storage.bicep`, `params/{dev,test,prod}.bicepparam` |
| [`03-anti-pattern-parts-bin`](./03-anti-pattern-parts-bin/) | A module that exposes every property, and a review diary on why it fails |
| [`04-registry`](./04-registry/) | Publish to a private ACR and consume `br/northstar:storage:1.0.0` (opt-in) |
| [`05-breaking-change`](./05-breaking-change/MIGRATION.md) | v1 -> v2 (new required parameter, renamed output) and a migration guide |
| [`break-it`](./break-it/README.md) | Four deliberate failures with expected errors and fixes |
| [`evidence`](./evidence/) | Generated reports: [flat vs module](./evidence/refactor-comparison.md), [breaking-change blast radius](./evidence/blast-radius.md) |
| [`tests`](./tests/) | Contract tests, equivalence test, contract diff, report generators |
| [`docs`](./docs/) | [Boundary checklist](./docs/boundary-checklist.md), [contract template](./docs/contract-template.md) |

## What the tests prove

- **Contract:** the module has exactly two parameters (`environment`, `skuName`), constrained with
  `@allowed`, and two outputs. HTTPS-only, TLS 1.2, no public blob access, 30-day retention,
  location and tags are literals inside the module.
- **Bad inputs fail:** `environment=staging`, `skuName=Premium_LRS`, and trying to pass
  `minimumTlsVersion` are all rejected by the Bicep compiler (checked offline), and the compiled ARM
  template keeps `allowedValues` so ARM rejects the same values at deployment.
- **Refactor is safe:** `what-if-equivalence.ps1` compiles 01 and 02, resolves variables and
  parameters across the module boundary, and compares every deployed resource. Mutating the module
  (e.g. retention 30 -> 31) makes it fail.
- **Contrast:** the parts-bin module has 18 parameters (none constrained) and 7 outputs, and a caller
  that disables HTTPS-only, uses TLS 1.0, opens public blob access, drops retention and omits all tags
  compiles cleanly. These counts are measured on the files in this repo.
- **Versioning:** `contract-diff.ps1` classifies v1 -> v2 as a **major** change; an un-migrated
  caller fails to compile against v2.

## Evidence you can regenerate

```powershell
./tests/compare-before-after.ps1   # writes evidence/refactor-comparison.md
./tests/blast-radius.ps1          # writes evidence/blast-radius.md
```
Both are offline and deterministic. The first measures line counts and parameter surface of 01, 02 and 03; its three-copy row is labelled as a projection, not a measurement. The second re-points every caller of v1 at v2 and reports which break.

## Extend it

1. **Add an approved SKU.** Add `Standard_GRS` to `skuName` in the module. Run `contract-diff.ps1` against the old file and confirm it asks for a *minor* bump, then decide whether `main.bicep` should ever select it.
2. **Add an output.** Return `primaryBlobEndpoint` from the module and the parent. Update `contract-tests.ps1` so it expects three outputs, and write down in the [contract template](./docs/contract-template.md) who will consume it.
3. **Write your own break-it.** Make retention a parameter in a copy of the module, add it as a fifth scenario in `break-it/`, and have `break-it/run.ps1` prove which check catches it.

## Opt-in live paths

| What | How | Needs |
|---|---|---|
| Real what-if equivalence | `./tests/what-if-equivalence.ps1 -Live -ResourceGroup <scratch-rg>` | `az login`, an existing scratch resource group (creates one storage account) |
| ARM-side validation of bad inputs | `./tests/contract-tests.ps1 -Live -ResourceGroup <scratch-rg>` | `az login` |
| Publish and consume from a registry | See [`04-registry`](./04-registry/README.md) | An ACR you own |

Manual deploy of one environment, as in the story:

```bash
az bicep build --file 02-extracted/main.bicep
az deployment group what-if -g rg-northstar-dev -f 02-extracted/main.bicep -p environment=dev
az deployment group create -n northstar-storage-dev-v1 -g rg-northstar-dev -f 02-extracted/main.bicep -p environment=dev
```

## Known limits

- The offline equivalence test compares compiled, resolved templates. It does not ask Azure; the live
  `-Live` mode does. Neither covers drift in existing resources.
- Offline tests cannot show how Azure Resource Manager or Azure Policy will respond; only live runs do.
  Modules are not a substitute for Azure Policy or RBAC.
- Registry publishing/restoring (`04-registry`) is not exercised in CI. Its alias points at a
  placeholder registry (`northstarexample.azurecr.io`).
- The module hard-codes `westeurope` and the tag values because that is the story's contract; a real
  platform module would likely parameterize more deliberately.
- The refactor report compares the templates in this repository. It does not establish savings for other teams or deployments.
- `@description` and user-defined types are worth adding to published modules, but are left out so
  the module matches the story; the [contract template](./docs/contract-template.md) shows what to document.
- The storage API version is `2023-05-01`, matching the story. Newer versions exist; the other two Bicep
  lessons use `2025-06-01`. Upgrade it like any other module change: review `what-if` first.
- Tested with Bicep CLI 0.45.15 (pinned in `.bicep-version`).

## Where to go next

| Repo | What it covers |
|---|---|
| [lesson-bicep-first-deployment](https://github.com/benceroth/lesson-bicep-first-deployment) | Your first Bicep deployment, step by step |
| [lesson-bicep-private-storage](https://github.com/benceroth/lesson-bicep-private-storage) | Close the public path to Azure Storage |

## License

[MIT](./LICENSE). See also [SECURITY.md](./SECURITY.md) and [CONTRIBUTING.md](./CONTRIBUTING.md).

<sub>[Bence Roth](https://broth.hu/)</sub>

</details>
