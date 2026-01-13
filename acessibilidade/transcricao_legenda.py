from openai import OpenAI
from pydub import AudioSegment
from dotenv import load_dotenv

load_dotenv()

client = OpenAI()

nome_arquivo = ""
caminho_arquivo = f"estudos/legendas/{nome_arquivo}.mp3"
extensao_arquivo = caminho_arquivo.split(".")[1]

audio = AudioSegment.from_file(caminho_arquivo, format=extensao_arquivo)
audio.export(f"audio.mp3", format="mp3")

prompt = f""

with open("audio.mp3", "rb") as arquivo_audio:
    transcricao = client.audio.transcriptions.create(
        file=arquivo_audio,
        model="whisper-1",
        prompt=prompt,
        response_format="srt",
        temperature=0.5,
        language="pt"
    )

print(transcricao)

with open("legenda.srt", "w", encoding="utf-8") as arquivo_leg:
    arquivo_leg.write(transcricao)