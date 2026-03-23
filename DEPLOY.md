# Deploy Guide

## 1. Functions environment

Create `functions/.env` from `functions/.env.example`.

```bash
cp functions/.env.example functions/.env
```

Fill in:

```text
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-5.4
```

## 2. Firebase project binding

Create `.firebaserc` from `.firebaserc.example`.

```bash
cp .firebaserc.example .firebaserc
```

Then replace:

```json
{
  "projects": {
    "default": "your-firebase-project-id"
  }
}
```

with your real Firebase project id.

## 3. Firebase login

If your CLI token is stale, reauthenticate:

```bash
firebase login --reauth
```

## 4. Deploy rules and functions

```bash
firebase deploy --only firestore:rules,functions
```

## 5. Optional deploy with explicit project

If you do not want to use `.firebaserc`:

```bash
firebase deploy --only firestore:rules,functions --project your-firebase-project-id
```

## 6. Verify

- Firestore rules are updated
- `generateAutobiography` function is deployed
- App can create autobiography drafts from saved conversations
