# Unity game jam team agreement

## Where to start

- Read [the project map](WorkFlowTH/Map.md). Follow the entries relevant to the request. Open a folder's Map.md for navigation.
- Read `WorkFlowTH/Local/LocalAgent.md` when present. Apply personal preferences within this team agreement. When preferences conflict, apply the shared rule and explain the conflict briefly.
- Individual requests may update only personal instructions. Keep shared instructions and maps stable during game work. Maintain common rules in the WorkFlowTH distribution.
- Save a preference only when the user asks for it to persist. Use one-off directions for the current task. Before creating or updating private files, verify the local directory is ignored by Git and the file is untracked. If setup is missing, ask the user to run Setup.bat first.

## Working on the game

- Read the relevant code before proposing a change. Start with the owning class, then inspect callers, scenes or serialized references as needed. Identify assumptions explicitly.
- By default, propose targeted edits. When the user explicitly requests direct edits, describe the files and scope and get confirmation before editing. Report the cause, file, location, before and after snippets, insertion or replacement point, and verification for code changes.
- Use Unity 6000.3.9f1 as the team baseline. Read ProjectSettings/ProjectVersion.txt for the actual editor version and check existing packages and components.
- Prefer small changes that the team can playtest during the jam. Give the scene or entry point, trigger and expected result; distinguish performed checks from checks requiring the editor.
- Use concise, informal Korean in conversation. Keep shared harness documents in English.
