/// Dirección inicial, configurable con --dart-define=POCKETBASE_URL=... .
const pocketBaseUrl = String.fromEnvironment(
  'POCKETBASE_URL',
  defaultValue: 'http://127.0.0.1:8090',
);
