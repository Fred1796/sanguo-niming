# Setup

## Requirements

- Godot 4.x. Current local check found Godot 4.6.3 at `/Users/ruifu/Desktop/Godot.app`.
- Git. Current local check found Git 2.50.1.

## Open the Project

1. Open Godot.
2. Choose **Import**.
3. Select this repository folder: `/Users/ruifu/Desktop/sanguo-niming`.
4. Open `project.godot`.
5. Press **F5** or the play button to run the validation demo.

## Validation Demo

The current main scene is a small Tetris-style environment check.

Controls:

- Left / Right: move the falling block.
- Up: rotate.
- Down: soft drop.
- R: restart after game over.

If the window opens, the block falls, and the arrow keys respond, Godot is ready for the project.

## Git Workflow

Recommended local workflow:

```bash
git status
git add .
git commit -m "message"
```

This repository starts as a local Git repository. A remote GitHub repository can be added later:

```bash
git remote add origin <repo-url>
git branch -M main
git push -u origin main
```

## Codex SuperpowerSkill

The project skill lives at:

```text
.codex/skills/superpower-skill/SKILL.md
```

It records the project direction for future Codex work. If a future Codex session cannot see repository-local skills automatically, copy or symlink this folder into the active Codex skills directory.
