# Publishing reference

Read this file for `/power-platform-wiki-update --publish`. The canonical wiki in `wiki/` never changes during publishing: `<plugin>/scripts/Export-Wiki.ps1` produces a converted copy that is pushed to the target wiki repository.

## Choose the target

| Target                              | When                                                                                        | Wiki repository                                                                   |
| ----------------------------------- | ------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| `azure-devops-wiki` (type `project`) | Default for projects on Azure DevOps                                                        | `https://dev.azure.com/<org>/<project>/_git/<WikiName>.wiki`, branch `wikiMaster` |
| `azure-devops-wiki` (type `code`)    | Wiki changes reviewed via PRs in an Azure Repos repo of the **same** project                | any Azure Repos repo + branch + folder ("Publish code as wiki")                   |
| `github-wiki`                       | Host repository on GitHub                                                                   | `https://github.com/<owner>/<repo>.wiki.git`, branch `master`                     |

## Format conversions (handled by `Export-Wiki.ps1`)

- **Azure DevOps Wiki**: `<Page>.md` + sibling `<Page>/` with `.order`; spaces → `-`, literal hyphens → `%2D`; absolute links (`/Mount/Requirements/REQ%2DSAL%2D001-Credit-check`); `[[_TOC_]]` on pages with 2+ `##` sections; images copied to `/.attachments/`. Never create or reorder bulk pages via UI/API — always push through git.
- **GitHub Wiki**: flat names (`Category-Page.md`, `index.md` → `Home.md`); `_Sidebar.md` and `_Footer.md` generated; images copied to `images/`.
- **Both**: front matter replaced by a compact metadata callout (`Updated` + IDs); links pointing outside `wiki/` become plain text; Mermaid fences stay standard.

## Procedure

1. Run lint first (`Test-WikiLint.ps1`); do not publish when errors are reported.
2. Clone the target wiki repository into a temp folder (credentials: Git Credential Manager / `gh` — never put tokens in files or URLs):

    ```powershell
    git clone <wiki-repo-url> $tmp
    ```

3. Export into the clone (for a code wiki, point `-OutPath` to the configured subfolder inside `$tmp`):

    ```powershell
    pwsh -NoProfile -File "<plugin>/scripts/Export-Wiki.ps1" -WikiPath wiki -OutPath $tmp -Target azure-devops -MountFolder "<mount or empty>" -ProjectName "<name>" -Clean
    ```

4. Review the JSON output (`warnings` should be empty or explained) and show `git -C $tmp status --short` to the user.
5. **Ask for explicit confirmation** before pushing to a shared wiki.
6. Commit and push:

    ```powershell
    git -C $tmp add -A
    git -C $tmp commit -m "docs(wiki): publish YYYY-MM-DD - N pages"
    git -C $tmp push
    ```

7. Clean up the temp folder and append a `publish` entry to `wiki/log.md`.
