"""PDF de términos y condiciones. El texto definitivo lo proporcionará la clienta (por confirmar):
basta con reemplazar app/static/terminos.txt."""
from io import BytesIO
from pathlib import Path

from reportlab.lib.pagesizes import letter
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer
from xml.sax.saxutils import escape

from ..models import Consultante
from ..utils import hoy

RUTA_TEXTO = Path(__file__).resolve().parent.parent / "static" / "terminos.txt"


def generar_pdf(c: Consultante) -> bytes:
    texto = RUTA_TEXTO.read_text(encoding="utf-8") if RUTA_TEXTO.exists() else "Texto pendiente."
    estilos = getSampleStyleSheet()
    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=letter, leftMargin=2.5 * cm, rightMargin=2.5 * cm,
                            topMargin=2.5 * cm, bottomMargin=2.5 * cm, title="Términos y condiciones")
    partes = [Paragraph("Términos y condiciones", estilos["Title"]),
              Paragraph(f"Consultante: {escape(c.nombre_completo)}", estilos["Normal"]),
              Paragraph(f"Fecha: {hoy().strftime('%d/%m/%Y')}", estilos["Normal"]),
              Spacer(1, 0.6 * cm)]
    for parrafo in [p.strip() for p in texto.split("\n\n") if p.strip()]:
        partes.append(Paragraph(escape(parrafo).replace("\n", "<br/>"), estilos["BodyText"]))
        partes.append(Spacer(1, 0.3 * cm))
    partes += [Spacer(1, 1.5 * cm), Paragraph("_______________________________", estilos["Normal"]),
               Paragraph("Firma de aceptación", estilos["Normal"])]
    doc.build(partes)
    return buffer.getvalue()
