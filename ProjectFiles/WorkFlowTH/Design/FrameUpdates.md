# Frame Updates

Use Update for small recurring tasks such as timers. Keep input, movement and UI responsibilities in their owning components. Cache reused component references and avoid per-frame searches, LINQ, string building and allocations.

Consider a shared tick, coroutine or event when object count, measured cost or debugging difficulty justifies the change.
