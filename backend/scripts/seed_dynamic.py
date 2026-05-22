import os
import sys
import uuid
import random
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from app.core.supabase_client import get_supabase_client

def seed():
    client = get_supabase_client()
    print("Limpiando datos antiguos...")
    # Podriamos borrar, pero para estar seguros solo añadiremos
    
    print("Creando Lotes (Batches)...")
    batch_ids = []
    

    print(f"{len(batch_ids)} lotes creados. Creando ventanas...")
    
    # Crear ventanas para cada lote
    for b_id in batch_ids:
        # 3 ventanas por lote
        for idx in range(3):
            window_res = client.table("windows").insert({
                "batch_id": b_id,
                "serial_number": f"WIN-{str(uuid.uuid4())[:6].upper()}"
            }).execute()
            print(f"Ventana añadida: {window_res.data[0]['serial_number']}")

    print("¡Base de datos sembrada con éxito!")

if __name__ == "__main__":
    seed()
