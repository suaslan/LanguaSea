class FakeResult:
    def __init__(self, rows):
        self.rows = rows

    def fetchone(self):
        return self.rows[0] if self.rows else None

    def fetchall(self):
        return self.rows


class FakeDb:
    def __init__(self, rules):
        self.rules = rules
        self.queries = []

    def execute(self, query, params=None):
        self.queries.append((query, params))
        for fragment, rows in self.rules:
            if fragment in query:
                return FakeResult(rows)
        return FakeResult([])

    def ran(self, fragment):
        return sum(1 for query, _ in self.queries if fragment in query)
