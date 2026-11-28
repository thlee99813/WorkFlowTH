# Components and UI

Find the component that owns the state before adding behavior. Let UI read or subscribe to that state. For example, the health component applies damage and reports the resulting health; the health bar displays it.

Follow existing scene and prefab wiring. Report missing required references with the object and field name. Use an interface when callers already need to invoke the same action on different implementations.
