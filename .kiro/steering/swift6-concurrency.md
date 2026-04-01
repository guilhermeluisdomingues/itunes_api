---
inclusion: auto
---

# Swift 6 Concurrency Guidelines

When writing or reviewing Swift code in this project, apply strict Swift 6 data-race safety principles. Be critical and precise — do not guess or use workarounds like `@unchecked Sendable` or `nonisolated(unsafe)` unless absolutely justified.

## Core Principles

- Swift 6 enforces complete data-race safety at compile time. Every mutable state must belong to exactly one isolation domain.
- Prefer value types (structs, enums) over reference types. They are `Sendable` by default when all stored properties are `Sendable`.
- Reference types (classes) must either be `Sendable` (all properties immutable + `final`) or isolated to an actor/`@MainActor`.

## Actor Isolation

- `@MainActor` classes: Use for anything that touches UI state — ViewModels, UI services, observable objects.
- `@Observable` requires `class`. Always pair it with `@MainActor` since SwiftUI observes on the main thread.
- `deinit` is always `nonisolated` in Swift 6. Do NOT call isolated methods from `deinit`. Either remove `deinit` (preferred if cleanup happens elsewhere) or only access `Sendable`/value-type stored properties directly.
- Do NOT use `MainActor.assumeIsolated` in closures from KVO, NotificationCenter, or other callback-based APIs. Instead, use `Task { @MainActor in }` to hop to the main actor safely.

## Sendable Conformance

- Structs with all `Sendable` stored properties are implicitly `Sendable`.
- Use `@unchecked Sendable` only for types that manage their own thread safety (e.g., types using locks). Document why.
- Closures crossing isolation boundaries must be `@Sendable`. Captured values must be `Sendable`.
- `NSCache` is not `Sendable`. Wrap it in an actor or `@MainActor` class if shared.

## Protocols

- Protocols used across isolation domains should require `Sendable` conformance.
- `AudioServiceProtocol: AnyObject` — if only used from `@MainActor`, annotate the protocol with `@MainActor`.
- `NetworkServiceProtocol: Sendable` — network services should be `Sendable` since they may be called from any context.
- `CacheServiceProtocol: Sendable` — cache services using `@ModelActor` are already actor-isolated.

## Common Patterns

- KVO observers: Use `Task { @MainActor [weak self] in }` inside the closure, not `MainActor.assumeIsolated`.
- NotificationCenter observers: Same pattern — dispatch to `@MainActor` via `Task`.
- Timer publishers: Use `.onReceive` in SwiftUI views (already on `@MainActor`).
- `AVPlayer` time observers: The closure runs on the specified queue. Use `Task { @MainActor in }` to update `@MainActor`-isolated state.

## What NOT to Do

- Do NOT use `nonisolated(unsafe)` to silence warnings. Fix the isolation instead.
- Do NOT use `@unchecked Sendable` on classes with mutable state unless they use locks.
- Do NOT call `@MainActor`-isolated methods from `deinit`.
- Do NOT use `DispatchQueue.main.async` for actor hopping — use `Task { @MainActor in }` or `await MainActor.run { }`.
- Do NOT mark a class as `Sendable` if it has mutable stored properties (unless it's an actor).

## Review Checklist

Before submitting any Swift code, verify:
1. All `@Observable` classes have `@MainActor`
2. All closures crossing isolation boundaries use `Task { @MainActor in }` or are `@Sendable`
3. No `deinit` calls isolated methods
4. All protocol conformances match isolation requirements
5. No `@unchecked Sendable` without documented justification
6. Value types are preferred over reference types where possible
