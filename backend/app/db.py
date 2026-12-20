import os

from dotenv import load_dotenv
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

load_dotenv()

_pool = None


def get_pool():
    # Bağlantı havuzu: her istekte sıfırdan bağlanmak yerine açık bağlantılar tekrar kullanılır.
    global _pool
    if _pool is None:
        _pool = ConnectionPool(
            kwargs={
                "host": os.getenv("DB_HOST"),
                "port": os.getenv("DB_PORT"),
                "dbname": os.getenv("DB_NAME"),
                "user": os.getenv("DB_USER"),
                "password": os.getenv("DB_PASSWORD"),
                "row_factory": dict_row,
                "connect_timeout": 10,
            },
            min_size=1,
            max_size=int(os.getenv("DB_POOL_SIZE", "5")),
            timeout=15,
            # Uzun süre boşta kalıp kopmuş bir bağlantı kullanıcıya verilmez.
            check=ConnectionPool.check_connection,
            open=True,
        )
    return _pool


def close_pool():
    global _pool
    if _pool is not None:
        _pool.close()
        _pool = None


def get_db():
    with get_pool().connection() as connection:
        yield connection
