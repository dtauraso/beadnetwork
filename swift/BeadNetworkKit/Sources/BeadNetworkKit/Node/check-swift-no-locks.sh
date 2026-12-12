#!/usr/bin/env bash

# PLACEMENT: swift/**/*.swift | no lock, semaphore or atomic anywhere in the Swift app; a task owns its state and talks over its inbox
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PATTERN='\b(NSLock|NSRecursiveLock|NSCondition|NSConditionLock|Mutex|OSAllocatedUnfairLock|os_unfair_lock|DispatchSemaphore|pthread_mutex|pthread_rwlock|ManagedAtomic|UnsafeAtomic|Atomic)\b|^\s*import\s+(Synchronization|Atomics)\b|\.sync\s*\{|DispatchQueue\('

hits="$(grep -rnE "$PATTERN" --include='*.swift' swift || true)"

if [[ -z "$hits" ]]; then
  exit 0
fi

echo "LOCK OR ATOMIC IN THE SWIFT APP: a node task, the clock and the animation each own"
echo "their state and are reached only through their inbox (MODEL.md). A lock, semaphore, atomic"
echo "or synchronous queue hop shares state between them instead — send a message:"
printf '  %s\n' "$hits"
exit 1
