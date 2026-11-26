> **AI agents:** follow every rule and architectural constraint in [`AGENTS.md`](AGENTS.md) before making changes.

# Contributing to Slay

Thank you for your interest in contributing to **Slay**, a cross-platform task manager, focus timer, and personal finances application built with Flutter and backed by Supabase with offline support.

## Reporting bugs

When reporting an issue on GitHub, please provide:

1. **Steps to reproduce** the issue clearly and concisely.
2. **Connectivity state**: indicate whether the problem occurred while connected to the internet, offline, or during network transitions.
3. **Target platform & environment**:
   - For Android: Android version (e.g., Android 13, 14), device model, and architecture (`arm64-v8a`, etc.).
   - For Linux or Windows: distribution / OS release.
4. **Expected vs. actual behavior**, including relevant log snippets or error messages shown in the application.

## Proposing changes (Pull Requests)

1. **Branching model**:
   - Create your working branch from `dev`:
     ```bash
     git checkout dev
     git pull
     git checkout -b <prefix>/<short-description>
     ```
   - Allowed branch prefixes:
     - `fix/`: targeted bug fixes.
     - `feat/`: new features.
     - `chore/`: maintenance, refactoring, dependencies.
     - `docs/`: documentation improvements.
   - All pull requests must target the `dev` branch. The `main` branch only receives verified merges after validation on a physical Android device and Linux desktop.
   - Keep each pull request focused on a single task or fix.

2. **Commit style**:
   - Write commit messages in **Spanish**, matching the project history.
   - Use the imperative mood in present tense: `"fix: ..."`, `"feat: ..."`, `"chore: ..."`.
   - Keep the subject line under 72 characters.
   - **No emojis** in commit titles or descriptions.
   - **No author signatures**: do not include `Co-Authored-By` or AI attribution trailers.

3. **Development environment**:
   - Install dependencies:
     ```bash
     flutter pub get
     ```
   - Generate code (Drift database, Freezed models, JSON serialization):
     ```bash
     dart run build_runner build --delete-conflicting-outputs
     ```
   - Configure local credentials:
     ```bash
     cp .env.example .env
     ```
     Provide `SUPABASE_URL` and `SUPABASE_ANON_KEY` for your Supabase instance.
   - Run the development scripts:
     ```bash
     ./run.sh linux       # Run on Linux desktop
     ./run.sh android     # Run on connected Android device
     ./run.sh analyze     # Run static analysis
     ./run.sh test        # Run unit tests
     ```

4. **Verification before submitting a PR**:
   Before opening a pull request, verify that:
   - Static analysis passes cleanly:
     ```bash
     flutter analyze --no-pub
     ```
   - Automated tests succeed:
     ```bash
     flutter test
     ```
   - Unit tests are added in `test/` (mirroring `lib/`) for new business logic in data or domain layers.

5. **Security & scope constraints**:
   - **Never commit secrets**: `.env`, `android/key.properties`, release keystores (`.jks`), and Supabase `service_role` keys must never be committed.
   - **No database or RLS alterations** without a dedicated, approved brief.
   - Do not add runtime dependencies without prior discussion.
