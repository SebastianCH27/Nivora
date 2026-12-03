"""Regenera los contratos Flutter desde OpenAPI usando solo la biblioteca estandar."""
import hashlib
import json
from pathlib import Path

frontend = Path(__file__).resolve().parents[1]
fuente = frontend.parent / "nivora-backend" / "documentacion" / "openapi.json"
salida = frontend / "lib" / "src" / "contrato_administracion.dart"
contenido = fuente.read_bytes()
api = json.loads(contenido)
operaciones = {}
definiciones = {}

def recordar(valor):
    if isinstance(valor, dict):
        referencia = valor.get("$ref")
        if referencia:
            nombre = referencia.split("/")[-1]
            if nombre not in definiciones:
                definiciones[nombre] = {}
                definiciones[nombre] = reducir(api["components"]["schemas"][nombre])
        for hijo in valor.values():
            recordar(hijo)
    elif isinstance(valor, list):
        for hijo in valor:
            recordar(hijo)

def reducir(valor):
    if isinstance(valor, dict):
        ignoradas = {"description", "examples", "example", "title", "x-java-types", "x-java-type", "writeOnly"}
        resultado = {k: reducir(v) for k, v in valor.items() if k not in ignoradas}
        recordar(resultado)
        return resultado
    if isinstance(valor, list):
        return [reducir(v) for v in valor]
    return valor

for ruta, metodos in api["paths"].items():
    if not any(parte in ruta for parte in ("/administracion/", "/supervision/", "/administradores/")):
        continue
    for metodo, operacion in metodos.items():
        if metodo not in {"get", "post", "put", "delete"}:
            continue
        contrato = {}
        for estado, respuesta in operacion["responses"].items():
            if estado in {"200", "201", "202", "204"}:
                esquema = respuesta.get("content", {}).get("application/json", {}).get("schema", {})
                contrato = {"status": int(estado), "response": reducir(esquema)}
                break
        contrato.update(path=ruta, method=metodo.upper(), permissions=operacion.get("x-permisos-requeridos", []))
        if "requestBody" in operacion:
            contrato["request"] = reducir(operacion["requestBody"]["content"]["application/json"]["schema"])
        operaciones[operacion["operationId"]] = contrato

serializado = json.dumps({"operations": operaciones, "definitions": definiciones}, ensure_ascii=False, separators=(",", ":"))
cabecera = "// Generado desde nivora-backend/documentacion/openapi.json; sin datos de usuarios.\n"
cabecera += "// Origen SHA-256: " + hashlib.sha256(contenido).hexdigest() + "\n"
texto = cabecera + "import 'dart:convert';\n\n"
texto += "final Map<String, dynamic> contratoAdministracion = jsonDecode(r\"\"\"" + serializado + "\"\"\") as Map<String, dynamic>;\n"
salida.write_text(texto, encoding="utf-8")
print(f"Contrato generado: {len(operaciones)} operaciones y {len(definiciones)} esquemas.")
