"""Carga grupos de nodos desde CSV e interpola cada curva con PCHIP."""

import csv
import math
from bisect import bisect_right
from collections import defaultdict
from collections.abc import Iterable, Mapping
from fractions import Fraction
from numbers import Real
from pathlib import Path
from typing import TypeAlias


Curvas: TypeAlias = Mapping[str, "_Pchip"]
BANDA_POR_DEFECTO = 0.0005


class _Pchip:
    def __init__(self, xs: list[float], ys: list[float]):
        self.x = tuple(xs)
        self.y = tuple(ys)
        self._pendientes = self._calcular_pendientes()

    def _calcular_pendientes(self) -> tuple[float, ...]:
        h = [x_siguiente - x for x, x_siguiente in zip(self.x, self.x[1:])]
        delta = [
            (y_siguiente - y) / ancho
            for y, y_siguiente, ancho in zip(self.y, self.y[1:], h)
        ]
        if len(delta) == 1:
            return (delta[0], delta[0])

        pendientes = [0.0] * len(self.x)
        for i in range(1, len(self.x) - 1):
            anterior, siguiente = delta[i - 1], delta[i]
            if anterior * siguiente > 0:
                w1 = 2 * h[i] + h[i - 1]
                w2 = h[i] + 2 * h[i - 1]
                pendientes[i] = (w1 + w2) / (w1 / anterior + w2 / siguiente)

        pendientes[0] = self._pendiente_extremo(
            h[0], h[1], delta[0], delta[1]
        )
        pendientes[-1] = self._pendiente_extremo(
            h[-1], h[-2], delta[-1], delta[-2]
        )
        return tuple(pendientes)

    @staticmethod
    def _pendiente_extremo(
        h_extremo: float, h_vecino: float, delta_extremo: float, delta_vecino: float
    ) -> float:
        pendiente = (
            (2 * h_extremo + h_vecino) * delta_extremo
            - h_extremo * delta_vecino
        ) / (h_extremo + h_vecino)
        if pendiente * delta_extremo <= 0:
            return 0.0
        if (
            delta_extremo * delta_vecino < 0
            and abs(pendiente) > 3 * abs(delta_extremo)
        ):
            return 3 * delta_extremo
        return pendiente

    def __call__(self, valor: float) -> float:
        i = min(bisect_right(self.x, valor) - 1, len(self.x) - 2)
        ancho = self.x[i + 1] - self.x[i]
        t = (valor - self.x[i]) / ancho
        t2, t3 = t * t, t * t * t
        return (
            (2 * t3 - 3 * t2 + 1) * self.y[i]
            + (t3 - 2 * t2 + t) * ancho * self._pendientes[i]
            + (-2 * t3 + 3 * t2) * self.y[i + 1]
            + (t3 - t2) * ancho * self._pendientes[i + 1]
        )


def cargar_curvas(archivo: str | Path) -> dict[str, _Pchip]:
    """Carga un CSV con columnas de grupo, ``x`` e ``y`` y devuelve sus curvas.

    Se aceptan archivos delimitados por coma, punto y coma o tabulador. Los
    grupos pueden llamarse ``grupo`` o ``curva (la/ln)``. Los nodos se ordenan
    por x; cada grupo debe tener al menos dos x distintos.
    """
    ruta = Path(archivo)
    if not ruta.is_file():
        raise FileNotFoundError(f"No se encontró el archivo CSV: {ruta}")

    with ruta.open("r", encoding="utf-8-sig", newline="") as csv_file:
        muestra = csv_file.read(4096)
        csv_file.seek(0)
        try:
            dialecto = csv.Sniffer().sniff(muestra, delimiters=",;\t")
        except csv.Error:
            dialecto = csv.excel

        lector = csv.DictReader(csv_file, dialect=dialecto)
        columnas = {
            (nombre or "").strip().lower(): nombre
            for nombre in (lector.fieldnames or [])
        }
        grupo_columna = columnas.get("grupo") or columnas.get("curva (la/ln)")
        faltantes = {"x", "y"} - columnas.keys()
        if grupo_columna is None:
            faltantes.add("grupo (o curva (la/ln))")
        if faltantes:
            raise ValueError(
                f"El CSV debe incluir grupo (o curva (la/ln)), x, y. "
                f"Faltan: {', '.join(sorted(faltantes))}"
            )

        nodos: dict[str, list[tuple[float, float]]] = defaultdict(list)
        for numero_fila, fila in enumerate(lector, start=2):
            grupo = (fila.get(grupo_columna) or "").strip()
            if not grupo:
                raise ValueError(f"Grupo vacío en la fila {numero_fila} del CSV.")
            try:
                x = float(fila.get(columnas["x"], "").strip())
                y = float(fila.get(columnas["y"], "").strip())
            except (AttributeError, ValueError) as error:
                raise ValueError(
                    f"Coordenadas x/y no numéricas en la fila {numero_fila}."
                ) from error
            if not math.isfinite(x) or not math.isfinite(y):
                raise ValueError(
                    f"Coordenadas x/y no finitas en la fila {numero_fila}."
                )
            nodos[grupo].append((x, y))

    if not nodos:
        raise ValueError(f"El CSV no contiene nodos: {ruta}")

    curvas: dict[str, _Pchip] = {}
    for grupo, puntos in nodos.items():
        puntos.sort(key=lambda punto: punto[0])
        xs = [punto[0] for punto in puntos]
        if len(xs) < 2:
            raise ValueError(
                f"El grupo {grupo!r} necesita al menos dos nodos."
            )
        if any(x_actual == x_anterior
               for x_anterior, x_actual in zip(xs, xs[1:])):
            raise ValueError(f"El grupo {grupo!r} tiene valores x duplicados.")
        ys = [punto[1] for punto in puntos]
        curvas[grupo] = _Pchip(xs, ys)

    return curvas


def _curva_y_consultas(
    curvas: Curvas, grupo: str, x: Real | Iterable[Real]
) -> tuple[_Pchip, list[float], bool]:
    try:
        curva = curvas[str(grupo)]
    except KeyError as error:
        raise KeyError(f"No existe una curva para el grupo {grupo!r}.") from error

    es_escalar = isinstance(x, Real) and not isinstance(x, bool)
    if es_escalar:
        consultas = [float(x)]
    else:
        if isinstance(x, (str, bytes)):
            raise TypeError("x debe ser un número o una secuencia de números.")
        try:
            consultas = [float(valor) for valor in x]
        except (TypeError, ValueError) as error:
            raise TypeError(
                "x debe ser un número o una secuencia de números."
            ) from error

    minimo, maximo = float(curva.x[0]), float(curva.x[-1])
    for consulta in consultas:
        if not math.isfinite(consulta):
            raise ValueError("Los valores de x deben ser finitos.")
        if consulta < minimo or consulta > maximo:
            raise ValueError(
                f"x={consulta} está fuera del rango [{minimo}, {maximo}] "
                f"del grupo {grupo!r}; no se extrapola."
            )
    return curva, consultas, es_escalar


def interpolar(
    curvas: Curvas, grupo: str, x: Real | Iterable[Real]
) -> float | list[float]:
    """Interpola un x escalar (devuelve float) o una secuencia (devuelve lista)."""
    curva, consultas, es_escalar = _curva_y_consultas(curvas, grupo, x)
    valores = [float(curva(consulta)) for consulta in consultas]
    return valores[0] if es_escalar else valores


def _valor_relacion(valor: Real | str) -> float:
    if isinstance(valor, bool):
        raise TypeError("La relación l_a/l_n debe ser un número o una fracción.")
    try:
        relacion = float(Fraction(str(valor).replace(" ", "")))
    except (ValueError, ZeroDivisionError, TypeError) as error:
        raise ValueError(
            f"Relación l_a/l_n inválida: {valor!r}."
        ) from error
    if not math.isfinite(relacion) or relacion <= 0:
        raise ValueError("La relación l_a/l_n debe ser positiva y finita.")
    return relacion


def interpolar_entre_curvas(
    curvas: Curvas,
    relacion: Real | str,
    x: Real | Iterable[Real],
) -> float | list[float]:
    """Interpola en x y entre las curvas que encierran la relación l_a/l_n.

    La interpolación entre relaciones es lineal. Se requiere que x esté dentro
    del rango de ambas curvas vecinas; no se extrapola en ninguno de los ejes.
    La relación puede darse como número (0.75) o fracción ("3/4").
    """
    objetivo = _valor_relacion(relacion)
    curvas_por_relacion: dict[float, str] = {}
    for grupo in curvas:
        try:
            valor = _valor_relacion(grupo)
        except (TypeError, ValueError):
            continue
        if valor in curvas_por_relacion:
            raise ValueError(
                f"Los grupos {curvas_por_relacion[valor]!r} y {grupo!r} "
                f"representan la misma relación l_a/l_n ({valor})."
            )
        curvas_por_relacion[valor] = grupo

    relaciones = sorted(curvas_por_relacion)
    if not relaciones:
        raise ValueError("No hay grupos con relaciones l_a/l_n numéricas.")
    if objetivo < relaciones[0] or objetivo > relaciones[-1]:
        raise ValueError(
            f"La relación l_a/l_n={objetivo} está fuera del rango "
            f"[{relaciones[0]}, {relaciones[-1]}]; no se extrapola."
        )

    indice_superior = bisect_right(relaciones, objetivo)
    if indice_superior and relaciones[indice_superior - 1] == objetivo:
        grupo = curvas_por_relacion[relaciones[indice_superior - 1]]
        return interpolar(curvas, grupo, x)

    relacion_inferior = relaciones[indice_superior - 1]
    relacion_superior = relaciones[indice_superior]
    grupo_inferior = curvas_por_relacion[relacion_inferior]
    grupo_superior = curvas_por_relacion[relacion_superior]
    if isinstance(x, Real) and not isinstance(x, bool):
        consultas = x
    elif isinstance(x, (str, bytes)):
        consultas = x
    else:
        try:
            consultas = list(x)
        except TypeError:
            consultas = x
    y_inferior = interpolar(curvas, grupo_inferior, consultas)
    y_superior = interpolar(curvas, grupo_superior, consultas)
    proporcion = (objetivo - relacion_inferior) / (
        relacion_superior - relacion_inferior
    )

    if isinstance(y_inferior, list) and isinstance(y_superior, list):
        return [
            y0 + proporcion * (y1 - y0)
            for y0, y1 in zip(y_inferior, y_superior)
        ]
    if isinstance(y_inferior, float) and isinstance(y_superior, float):
        return y_inferior + proporcion * (y_superior - y_inferior)
    raise TypeError("x debe ser un número o una secuencia de números.")


def banda(
    curvas: Curvas,
    grupo: str,
    x: Real,
    semiancho: float = BANDA_POR_DEFECTO,
) -> tuple[float, float, float]:
    """Devuelve (límite inferior, interpolación, límite superior)."""
    if isinstance(x, bool) or not isinstance(x, Real):
        raise TypeError("x debe ser un número.")
    if not math.isfinite(semiancho) or semiancho < 0:
        raise ValueError("El semiancho debe ser un número finito no negativo.")
    valor = interpolar(curvas, grupo, x)
    if not isinstance(valor, float):
        raise TypeError("x debe ser un número.")
    return valor - semiancho, valor, valor + semiancho
