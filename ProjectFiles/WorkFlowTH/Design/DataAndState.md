# Data and State

Keep authored settings in ScriptableObject assets. Put current health, cooldowns and run progress on the runtime instance that owns them. Find the code that creates or restarts the run before changing reset behavior.

For a restart bug, change the value during play, restart through the game's normal entry point and check the initial value on the new run.
