# 404verch_proximityprompt

Modern 3D proximity prompts for FiveM (CFX) using a lightweight NUI.

- Supports **ESX** and **QBCore** job/gang gating (auto-detects if present)
- World-position or entity-attached prompts
- Tap or hold interactions (with progress bar)
- Exported API for other resources

## Install

1. Drop `404verch_proximityprompt` into your `resources/` folder
2. Add to your `server.cfg`:

```cfg
ensure 404verch_proximityprompt
```

## Docs

See the GitBook- docs

## Exports

- `exports['404verch_proximityprompt']:AddNewPrompt(data)`
- `exports['404verch_proximityprompt']:RemovePrompt(name)`
- `exports['404verch_proximityprompt']:UpdatePrompt(name, values)`
- `exports['404verch_proximityprompt']:SetPromptEnabled(name, state)`
