/// Conversión de fechas entre la app (hora local) y Supabase (UTC).
DateTime fechaDb(Object? v) => DateTime.parse(v as String).toLocal();

DateTime? fechaDbOpcional(Object? v) => v == null ? null : fechaDb(v);

String? isoDb(DateTime? d) => d?.toUtc().toIso8601String();
