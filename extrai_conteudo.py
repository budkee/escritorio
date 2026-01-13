import requests
import html2text
from bs4 import BeautifulSoup

# Pegando o conteúdo HTML da página
url = "https://www.fundobrasil.org.br/edital/lgbtqia-defendendo-direitos-2026/"
html = requests.get(url).text

conteudo_extraido =  BeautifulSoup(html, "html.parser")
texto = conteudo_extraido.get_text(separator=' ')
# texto_limpo = ' '.join(texto.split())
# print(soup.get_text())

h = html2text.HTML2Text()
print(h)
h.ignore_links = True
# h.body_width = 0
markdown = h.handle(html)
# Salvando o arquivo em formato Markdown
with open("conteudo_extraido.md", "w") as arquivo:
    arquivo.write(markdown)
    print("Conteúdo extraído e salvo em 'conteudo_extraido.md'")
