# fakes.py – Endpoint testleri için sahte veritabanı
#
# Gerçek veritabanına bağlanmadan endpoint'leri test etmeye yarar.
# FakeDb'ye "sorguda şu metin geçerse şu satırları döndür" kuralları verilir.
# Hangi sorguların çalıştığı da kaydedilir (ör. "kayıt yapıldı mı?" kontrolü için).


class FakeResult:
    def __init__(self, rows):
        self.rows = rows

    def fetchone(self):
        return self.rows[0] if self.rows else None

    def fetchall(self):
        return self.rows


class FakeDb:
    def __init__(self, rules):
        # rules: [(sorguda geçen metin, döndürülecek satırlar), ...]; ilk eşleşen kullanılır
        self.rules = rules
        self.queries = []

    def execute(self, query, params=None):
        self.queries.append((query, params))
        for fragment, rows in self.rules:
            if fragment in query:
                return FakeResult(rows)
        return FakeResult([])

    def ran(self, fragment):
        # Bu metni içeren kaç sorgu çalıştı?
        return sum(1 for query, _ in self.queries if fragment in query)
