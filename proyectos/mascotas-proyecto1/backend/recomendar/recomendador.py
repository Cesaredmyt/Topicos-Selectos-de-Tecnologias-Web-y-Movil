from abc import ABC, abstractmethod
from dataclasses import asdict, dataclass, field
from functools import lru_cache
from pathlib import Path

import joblib
import pandas as pd

from caso import CAMPOS
from reglas import NIVELES, nivel_minimo

CARPETA_MODELOS = Path(__file__).resolve().parent / "modelo"

MODELO_POR_DEFECTO = "bosque"

MODELOS = {
    "arbol": {
        "archivo": "modelo_urgencia.joblib",
        "nombre": "Árbol de decisión",
        "etiqueta_motivo": "árbol de decisión",
    },
    "bosque": {
        "archivo": "modelo_bosque.joblib",
        "nombre": "Random Forest",
        "etiqueta_motivo": "random forest",
    },
    "red": {
        "archivo": "modelo_red.joblib",
        "nombre": "Red neuronal (MLP)",
        "etiqueta_motivo": "red neuronal",
    },
}


@dataclass(frozen=True)
class Sugerencia:
    nivel: str
    motivo: str


@dataclass
class ResultadoRecomendacion:
    nivel: str
    confianza: float
    corregido_por_reglas: bool
    preferido_por_modelo: str
    motivo: str
    modelo: str
    modelo_nombre: str
    razones_reglas: list
    ranking: list
    proceso: list = field(default_factory=list)

    def a_dict(self):
        return asdict(self)


class RecomendadorIA(ABC):
    @abstractmethod
    def sugerir(self, caso: dict) -> Sugerencia:
        pass

    @abstractmethod
    def explicar(self, caso: dict) -> ResultadoRecomendacion:
        pass


class RecomendadorSklearn(RecomendadorIA):
    """Adapter: el modelo de scikit-learn habla en predict_proba; la plataforma, en niveles."""

    def __init__(self, clave: str):
        if clave not in MODELOS:
            raise ValueError(f"modelo desconocido: {clave}")
        info = MODELOS[clave]
        ruta = CARPETA_MODELOS / info["archivo"]
        if not ruta.exists():
            raise FileNotFoundError(
                f"No encuentro {ruta}. Entrene el modelo y cópielo a recomendar/modelo/."
            )
        self.clave = clave
        self.nombre = info["nombre"]
        self.etiqueta_motivo = info["etiqueta_motivo"]
        self._modelo = joblib.load(ruta)

    def sugerir(self, caso):
        resultado = self.explicar(caso)
        return Sugerencia(resultado.nivel, resultado.motivo)

    def explicar(self, caso):
        proceso = [
            {
                "paso": 1,
                "titulo": "Caso recibido",
                "detalle": "El servicio valida los 8 datos y se los pasa al adaptador.",
            },
            {
                "paso": 2,
                "titulo": f"El modelo ({self.nombre}) calcula probabilidades",
                "detalle": "predict_proba responde un porcentaje por cada nivel. Todavía no se elige nada.",
            },
        ]

        datos = pd.DataFrame([caso], columns=CAMPOS)
        probabilidades = self._modelo.predict_proba(datos)[0]
        ranking = sorted(
            [
                {"nivel": nivel, "confianza": round(float(p), 3)}
                for nivel, p in zip(self._modelo.classes_, probabilidades)
            ],
            key=lambda item: -item["confianza"],
        )
        preferido = ranking[0]["nivel"]

        proceso.append({
            "paso": 3,
            "titulo": "Ranking del modelo",
            "detalle": f"Prefiere {preferido} ({ranking[0]['confianza']:.0%}). Los demás quedan como alternativas.",
            "ranking": ranking,
        })

        # Las reglas de seguridad pueden subir el nivel, nunca bajarlo.
        minimo, razones = nivel_minimo(caso)
        corregido = NIVELES.index(preferido) < NIVELES.index(minimo)
        elegido = minimo if corregido else preferido
        confianza = next(item["confianza"] for item in ranking if item["nivel"] == elegido)

        proceso.append({
            "paso": 4,
            "titulo": "Las reglas de seguridad fijan un mínimo",
            "detalle": (
                f"Nivel mínimo que exigen las reglas: {minimo}"
                + (f" ({', '.join(razones)})." if razones else ". Ninguna regla aplicó.")
                + " Las reglas solo pueden subir el nivel, nunca bajarlo."
            ),
            "razones": razones,
        })

        if corregido:
            motivo = (
                f"las reglas de seguridad subieron el nivel de {preferido} a {elegido}: "
                + ", ".join(razones)
            )
        else:
            motivo = f"{self.etiqueta_motivo}, confianza {confianza:.0%}"

        proceso.append({
            "paso": 5,
            "titulo": "Nivel de atención sugerido",
            "detalle": motivo,
            "nivel": elegido,
            "corregido_por_reglas": corregido,
        })

        return ResultadoRecomendacion(
            nivel=elegido,
            confianza=confianza,
            corregido_por_reglas=corregido,
            preferido_por_modelo=preferido,
            motivo=motivo,
            modelo=self.clave,
            modelo_nombre=self.nombre,
            razones_reglas=razones,
            ranking=ranking,
            proceso=proceso,
        )


def modelos_disponibles():
    disponibles = []
    for clave, info in MODELOS.items():
        ruta = CARPETA_MODELOS / info["archivo"]
        disponibles.append({
            "id": clave,
            "nombre": info["nombre"],
            "archivo": info["archivo"],
            "listo": ruta.exists(),
        })
    return disponibles


@lru_cache(maxsize=8)
def obtener_recomendador(clave: str = MODELO_POR_DEFECTO) -> RecomendadorIA:
    return RecomendadorSklearn(clave or MODELO_POR_DEFECTO)
