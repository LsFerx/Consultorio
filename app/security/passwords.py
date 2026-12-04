import bcrypt


def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")


def verificar_password(password: str, password_hash: str) -> bool:
    try:
        return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("utf-8"))
    except ValueError:
        return False


# Hash fijo para comparar cuando el correo no existe (evita revelar por el tiempo de respuesta
# si el correo está registrado)
HASH_FALSO = hash_password("contrasena-inexistente")
