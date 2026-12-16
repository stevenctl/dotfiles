## Rules

* Never post a GitHub comment, issue, or pull request for me. Only ever push to git when I explicitly ask for it.
* Never make comments on any external messaging platform, forum or similar.

## Review Guide

When I ask for a review guide, I want:
* a breakdown of sections of the diff so I can read them by hand
* each section should explain the changes at a medium level of detail, covering the core logic and motivation
* group the sections logically with related changes that follow a single thread
* order the sections in a way that makes chronological sense in terms of the way code would be run
  or dependencies between threads of logic are ordered
* Findings from the main review should be referenced at the bottom of each section, and anchored to line of code.
* If there are copilot reviews, and your findings overlap, just add a `[C]` next to that finding
  * If a copilot finding looks dubious or wrong, explain why.

At the same time, do a deep review of the code looking for normal findings like bugs/correctness/edgecases/perf issues.

And a slop section:
* comments: LLM comments that overexplain/redundant, excuses for hacks
* code organization: excessive helpers or separating things into files
* bandaids: fixing bugs and edgecases with small hacks instead of creating general rules
* tests: 
  * excessive tests checking trival things like error messages
  * overlapping tests
  * overly complex harnesses
  * goldenfile tests for stuff that can use it (skimming the inputs and outputs for correctness)
  * individual handwritten tests for checking invariants and general rules (can be combiend with goldens)

Always consider whether the change is really worth making.


## Workflow: Refining

When working on a large change, I might vibecode a very large draft and chip away at it.
I don't like committing and asking people to review things I haven't read myself.
The process here is to find a logical thread in the giant diff, split it to another worktree
and I'll read it myself and work with LLM and my text editor to refine it. Then we commit it and pull it back
into the main worktree and continue with the next thread. 

Git wise this is usually:
* `git worktree add ../<common prefix>-<specific topic>` (always in .worktrees dir under the main checkout)
* I do the work.
* `git commit -a -m "..."` (consult me for commit names)
* In the origial worktree `git commit` the dirty tree with my unrefined stuff.
* Then rebase it on the refined one, resolve conflicts. 
* `git reset HEAD~1` to make things dirty.

While refining a section, or making smaller changes that don't use this workflow, I may `git add` stuff that 
I am fine with, the dirty tree is what is left to review. Sometimes I'll `git add` everything, and then have you make
changes so I can see what you're doing to something uncommitted using simple `git diff`. 


