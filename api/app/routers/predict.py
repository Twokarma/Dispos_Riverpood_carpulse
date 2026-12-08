"""POST /v1/predict: calcula el riesgo y sus factores. No guarda nada."""

from fastapi import APIRouter, Depends

from app.deps import get_loaded_model
from app.inference.loader import LoadedModel
from app.schemas.patient import PatientInput
from app.schemas.prediction import PredictionOut
from app.services.predictor import predict

router = APIRouter(prefix="/v1", tags=["predicción"])


# Qué hace: valida el chequeo, calcula la probabilidad y los factores de riesgo.
# Devuelve: un PredictionOut. Los datos recibidos no se guardan.
@router.post("/predict", response_model=PredictionOut)
def predict_risk(patient: PatientInput,
                 loaded: LoadedModel = Depends(get_loaded_model)) -> PredictionOut:
    return predict(loaded, patient.model_dump())
