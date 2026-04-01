//
//  ScreenState.swift
//  itunes_api_poc
//

import Foundation

enum ScreenState<T: Sendable>: Sendable {
    case loading
    case loaded(T)
    case empty
    case error(String)
}
