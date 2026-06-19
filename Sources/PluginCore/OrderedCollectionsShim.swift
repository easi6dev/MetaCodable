//  OrderedCollectionsShim.swift
//  PluginCore
//
//  Self-contained insertion-ordered Dictionary/Set replacing swift-collections'
//  `OrderedCollections` for the macro plugin host. MetaCodable only needs these for
//  deterministic coding-key ordering during expansion; dropping the swift-collections
//  dependency lets the host macro build from source without sharing the app's dynamic
//  `OrderedCollections` product (which cannot be both host-static and app-dynamic under
//  Tuist's global-per-name product types).

/// An insertion-ordered dictionary covering the subset of `OrderedCollections.OrderedDictionary`
/// that PluginCore uses.
struct OrderedDictionary<Key: Hashable, Value>: Sequence, ExpressibleByDictionaryLiteral {
    private var order: [Key] = []
    private var storage: [Key: Value] = [:]

    init() {}

    init(dictionaryLiteral elements: (Key, Value)...) {
        for (key, value) in elements { self[key] = value }
    }

    subscript(key: Key) -> Value? {
        get { storage[key] }
        set {
            if let newValue {
                if storage.updateValue(newValue, forKey: key) == nil { order.append(key) }
            } else if storage.removeValue(forKey: key) != nil {
                order.removeAll { $0 == key }
            }
        }
    }

    var isEmpty: Bool { order.isEmpty }
    var count: Int { order.count }
    var keys: [Key] { order }
    var values: [Value] { order.map { storage[$0]! } }

    mutating func reserveCapacity(_ minimumCapacity: Int) {
        order.reserveCapacity(minimumCapacity)
        storage.reserveCapacity(minimumCapacity)
    }

    func makeIterator() -> AnyIterator<(key: Key, value: Value)> {
        var index = 0
        return AnyIterator {
            guard index < order.count else { return nil }
            let key = order[index]
            index += 1
            return (key: key, value: storage[key]!)
        }
    }
}

/// An insertion-ordered set covering the subset of `OrderedCollections.OrderedSet` that
/// PluginCore uses.
struct OrderedSet<Element: Hashable>: Sequence, ExpressibleByArrayLiteral {
    private var order: [Element] = []
    private var members: Set<Element> = []

    init() {}

    init<S: Sequence>(_ elements: S) where S.Element == Element {
        for element in elements { append(element) }
    }

    init(arrayLiteral elements: Element...) {
        for element in elements { append(element) }
    }

    @discardableResult
    mutating func append(_ element: Element) -> (inserted: Bool, index: Int) {
        if let existing = order.firstIndex(of: element) { return (false, existing) }
        members.insert(element)
        order.append(element)
        return (true, order.count - 1)
    }

    @discardableResult
    mutating func insert(_ element: Element) -> (inserted: Bool, memberAfterInsert: Element) {
        let result = append(element)
        return (result.inserted, element)
    }

    func contains(_ element: Element) -> Bool { members.contains(element) }

    var isEmpty: Bool { order.isEmpty }
    var count: Int { order.count }
    var elements: [Element] { order }

    func makeIterator() -> IndexingIterator<[Element]> { order.makeIterator() }
}
