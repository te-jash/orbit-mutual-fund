/// Testable error scenarios supported by the mock API interceptor.
enum MockErrorScenario {
  /// Returns normal fixture responses.
  none,

  /// Simulates a connection error (`DioExceptionType.connectionError`).
  networkFailure,

  /// Simulates a receive timeout (`DioExceptionType.receiveTimeout`).
  timeout,

  /// Simulates an HTTP 500 internal server error.
  serverError,

  /// Returns a corrupted non-JSON string payload to verify safe parsing.
  invalidJson,

  /// Returns valid empty collections for testing empty UI states.
  emptyResponse,

  /// Fails only `page > 1` on transaction history to test inline retry (`TXN-03`).
  paginationFailure,
}

/// Configurable scenario controller allowing QA, demos, and automated tests
/// to trigger deterministic failure states without modifying production widgets.
class MockErrorSimulator {
  /// Creates a simulator initialized with [MockErrorScenario.none].
  MockErrorSimulator();

  MockErrorScenario _globalScenario = MockErrorScenario.none;
  final Map<String, MockErrorScenario> _endpointOverrides =
      <String, MockErrorScenario>{};

  /// Current fallback scenario applied when no endpoint override matches.
  MockErrorScenario get globalScenario => _globalScenario;

  /// Applies [scenario] to all endpoints without an explicit override.
  void setGlobalScenario(MockErrorScenario scenario) {
    _globalScenario = scenario;
  }

  /// Overrides the error scenario for any request whose path contains [pathContains].
  void setEndpointScenario(String pathContains, MockErrorScenario scenario) {
    _endpointOverrides[pathContains] = scenario;
  }

  /// Removes a previously registered override matching [pathContains].
  void clearEndpointScenario(String pathContains) {
    _endpointOverrides.remove(pathContains);
  }

  /// Resets the global scenario and removes all endpoint overrides.
  void resetAll() {
    _globalScenario = MockErrorScenario.none;
    _endpointOverrides.clear();
  }

  /// Resolves the active [MockErrorScenario] for the given request [path].
  MockErrorScenario scenarioFor(String path) {
    for (final entry in _endpointOverrides.entries) {
      if (path.contains(entry.key)) {
        return entry.value;
      }
    }
    return _globalScenario;
  }
}
