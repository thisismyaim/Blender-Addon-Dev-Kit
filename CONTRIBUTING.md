# Contributing to Blender (add-ons, core, fixes)

When you use this kit to **create add-ons**, **custom libraries**, or **fix Blender bugs**, your contributions to the Blender project must follow the **official Blender contributing process**.

**Primary reference:** [Contributing Code – Blender Developer Documentation](https://developer.blender.org/docs/handbook/contributing/)

---

## Before you start

- **Larger changes or new features:** [Contact developers](https://developer.blender.org/docs/handbook/communication/) in the relevant area first. Align on whether the feature is desired and how it should be designed.
- **Small fixes or small features:** You can open a pull request directly. See [Pull Requests](https://developer.blender.org/docs/handbook/contributing/pull_requests/).

---

## Rules to follow

### 1. Code and style

- Follow Blender’s **code guidelines**: no new warnings, comment your code, add documentation, follow the code style of the file you edit.
- **Python (add-ons):** [Python Style Guide](https://developer.blender.org/docs/handbook/guidelines/python_style_guide/)
- **Add-ons:** [Add-on Guidelines](https://developer.blender.org/docs/handbook/extensions/addons/guidelines/) and [Add-on Development Setup](https://developer.blender.org/docs/handbook/extensions/addons/development/)
- **C/C++ (core Blender):** [C/C++ Style Guide](https://developer.blender.org/docs/handbook/guidelines/c_style_guide/), [C/C++ Best Practices](https://developer.blender.org/docs/handbook/guidelines/c_best_practices/)
- **Commit messages:** [Commit message style](https://developer.blender.org/docs/handbook/guidelines/commit_messages/)

### 2. One topic per pull request

- Keep each pull request to **one topic**. One fix or one feature per PR.
- Refactors, new features, and bug fixes should be **separate code reviews** (separate PRs or separate commits in the same branch).

### 3. Ingredients of a pull request

Your PR description should include (where applicable):

1. **Description of the problem** that is addressed.
2. **Description of the proposed solution**, and why this is the best approach.
3. **Alternative solutions** considered, and why they are undesirable.
4. **Limitations** of the proposed solution.
5. **Mock-up of the UI** and how users will interact with the change (for features).

Short, clear sentences are enough. Examples: [D7533](https://developer.blender.org/D7533), [D6352](https://developer.blender.org/D6352).

### 4. Bug fixes and compile errors

- Include **how to reproduce** the issue that is fixed (similar to a bug report).

### 5. Bigger design changes

- Open a **Design task** first so that code review can focus on implementation.

### 6. Who maintains the code

- For larger changes, state **who will maintain** the new code (e.g. a Blender project member or yourself as a team member).

### 7. Documentation and assets

- Add **relevant documentation**. Images, screenshots, short videos, or .blend examples help; you can attach them to the PR on [projects.blender.org](https://projects.blender.org/).

### 8. Finding reviewers

- Check the [modules list](https://projects.blender.org/blender/blender/wiki) or browse the code and history to find who works on the area you’re changing.
- Assign suitable developers as reviewers. [CODEOWNERS](https://projects.blender.org/blender/blender/src/branch/main/.gitea/CODEOWNERS) can add reviewers automatically.
- For bigger changes, contact developers first to confirm the approach and find reviewers.

### 9. WIP pull requests

- Use the **`WIP:`** prefix in the PR title when the work is not ready for full review.
- **Remove `WIP:`** when you consider the PR ready for review (it does not need to be perfect, but it should meet the contribution guidelines).

---

## Quick links

| Topic | Link |
|-------|------|
| Contributing code | [Contributing Code](https://developer.blender.org/docs/handbook/contributing/) |
| Pull requests | [Pull Requests](https://developer.blender.org/docs/handbook/contributing/pull_requests/) |
| Commit messages | [Commit Messages](https://developer.blender.org/docs/handbook/guidelines/commit_messages/) |
| Python style (add-ons) | [Python Style Guide](https://developer.blender.org/docs/handbook/guidelines/python_style_guide/) |
| Add-on guidelines | [Add-on Guidelines](https://developer.blender.org/docs/handbook/extensions/addons/guidelines/) |
| C/C++ style (core) | [C/C++ Style Guide](https://developer.blender.org/docs/handbook/guidelines/c_style_guide/) |
| Communication | [Communication](https://developer.blender.org/docs/handbook/communication/) |

---

This kit only provides the development environment. The **contribution process and quality bar** are defined by the Blender project; follow the links above for the authoritative rules.
