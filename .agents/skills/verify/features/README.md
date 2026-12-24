# Feature map

| Feature | File | What it proves |
| --- | --- | --- |
| Lock and release | [lock-and-release.md](lock-and-release.md) | The countdown starts, ends and always releases |
| Cleaning window | [cleaning-window.md](cleaning-window.md) | The window tells the truth in every state |

## Baseline preconditions

Run Launch and Doctor from [SKILL.md](../SKILL.md) in the same shell. No permission is needed, and none may be granted.

## Proof rules

- The model must end every scenario with `locked=false`, except the ones that show a running lock.
- Compare each PNG with the state printed next to its name.
- Never prove locking by locking. Real key blocking stays "not verified" unless the user agrees to that exact step.
