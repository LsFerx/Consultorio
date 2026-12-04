from .auth import bp as auth_bp
from .consultantes import bp as consultantes_bp
from .finanzas import bp as finanzas_bp
from .resumen import bp as resumen_bp
from .salud import bp as salud_bp
from .sesiones import bp as sesiones_bp

BLUEPRINTS = [salud_bp, auth_bp, consultantes_bp, sesiones_bp, finanzas_bp, resumen_bp]
