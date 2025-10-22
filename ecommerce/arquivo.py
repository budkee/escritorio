import os
from PIL import Image
try:
    import pillow_heif
    pillow_heif.register_heif_opener()
except ImportError:
    print("Aviso: o suporte a HEIC requer a instalação de 'pillow-heif'. Use: pip install pillow-heif")


class ImageManager:
    def __init__(self, root_folder):
        self.root_folder = root_folder

    # ==============================
    # 1. Renomear pasta e arquivos
    # ==============================
    def custom_file_rename(self, filename, parent_folder_name, counter):
        name, ext = os.path.splitext(filename)
        if ext.lower() in (".jpg", ".png", ".jpeg"):
            new_name = f"{parent_folder_name}_{counter:02}{ext}"
            return new_name
        return filename

    def rename_folder(self, new_folder_name):
        parent_dir = os.path.dirname(self.root_folder)
        new_folder_path = os.path.join(parent_dir, new_folder_name)
        try:
            os.rename(self.root_folder, new_folder_path)
            self.root_folder = new_folder_path
            print(f"Pasta renomeada com sucesso para: {new_folder_name}")
        except PermissionError:
            print("Erro: Permissão negada ao tentar renomear a pasta.")

    def rename_files(self):
        counter = 0
        parent_folder_name = os.path.basename(self.root_folder)
        for dirpath, _, filenames in os.walk(self.root_folder):
            for filename in filenames:
                if filename.lower().endswith(('.jpg', '.png', '.jpeg')):
                    old_file_path = os.path.join(dirpath, filename)
                    new_file_name = self.custom_file_rename(filename, parent_folder_name, counter)
                    new_file_path = os.path.join(dirpath, new_file_name)
                    os.rename(old_file_path, new_file_path)
                    counter += 1
                    print(f"Arquivo renomeado: {new_file_name}")

    # ==============================
    # 2. Verificar tamanho dos arquivos
    # ==============================
    def check_file_sizes(self):
        total_size = 0
        print(f"\nTamanho dos arquivos em '{self.root_folder}':\n")
        for dirpath, _, filenames in os.walk(self.root_folder):
            for filename in filenames:
                file_path = os.path.join(dirpath, filename)
                file_size = os.path.getsize(file_path)
                total_size += file_size
                print(f"{filename}: {file_size / 1024:.2f} KB")
        print(f"\nTamanho total da pasta: {total_size / 1024:.2f} KB")

    # ==============================
    # 3. Comprimir imagens
    # ==============================
    def compress_image(self, input_path, output_path, quality=85, max_size=(2560, 2560)):
        with Image.open(input_path) as img:
            img.thumbnail(max_size)
            img.save(output_path, "JPEG", quality=quality)

    def compress_images(self, quality=85, max_size=(2560, 2560)):
        compressed_folder = os.path.join(self.root_folder, "compressed_images")
        os.makedirs(compressed_folder, exist_ok=True)
        print(f"\nCompactando imagens em '{self.root_folder}' e salvando em '{compressed_folder}':\n")

        for dirpath, _, filenames in os.walk(self.root_folder):
            for filename in filenames:
                if filename.lower().endswith('.jpg'):
                    input_path = os.path.join(dirpath, filename)
                    output_path = os.path.join(compressed_folder, filename)
                    self.compress_image(input_path, output_path, quality, max_size)
                    print(f"Imagem comprimida: {filename}")

    # ==============================
    # 4. Converter HEIC → JPG/PNG
    # ==============================
    def convert_heic(self, output_format="jpg"):
        """
        Converte imagens .HEIC na pasta para JPG, JPEG ou PNG.
        """
        supported_formats = ("jpg", "jpeg", "png")
        if output_format.lower() not in supported_formats:
            print("Formato inválido! Use: jpg, jpeg ou png.")
            return

        output_folder = os.path.join(self.root_folder, f"{output_format}")
        os.makedirs(output_folder, exist_ok=True)
        print(f"\nConvertendo arquivos .HEIC para {output_format.upper()}...\n")

        format_map = {
            "jpg": "JPEG",
            "jpeg": "JPEG",
            "png": "PNG"
        }

        for dirpath, _, filenames in os.walk(self.root_folder):
            for filename in filenames:
                if filename.lower().endswith(".heic"):
                    input_path = os.path.join(dirpath, filename)
                    base_name = os.path.splitext(filename)[0]
                    output_path = os.path.join(output_folder, f"{base_name}.{output_format}")

                    try:
                        with Image.open(input_path) as img:
                            img.save(output_path, format=format_map[output_format.lower()])
                            print(f"Convertido: {filename} → {base_name}.{output_format}")
                    except Exception as e:
                        print(f"Erro ao converter {filename}: {e}")


# ==============================
# Menu principal
# ==============================
def show_menu():
    print("\nMenu:")
    print("1. Renomear pasta e arquivos")
    print("2. Verificar o tamanho de cada arquivo")
    print("3. Comprimir imagens")
    print("4. Converter HEIC para JPG/PNG")
    print("5. Sair")


if __name__ == "__main__":
    while True:
        show_menu()
        choice = input("\nEscolha uma opção: ")

        if choice in ('1', '2', '3', '4'):
            root_folder = input("Digite o caminho completo da pasta: ")
            manager = ImageManager(root_folder)

            if choice == '1':
                new_name = input("Digite o novo nome da pasta: ")
                manager.rename_folder(new_name)
                manager.rename_files()

            elif choice == '2':
                manager.check_file_sizes()

            elif choice == '3':
                quality = int(input("Qualidade da compressão (0-100): "))
                width = int(input("Largura máxima: "))
                height = int(input("Altura máxima: "))
                manager.compress_images(quality, (width, height))

            elif choice == '4':
                fmt = input("Converter para (jpg/jpeg/png): ").lower()
                manager.convert_heic(fmt)

        elif choice == '5':
            print("Saindo...")
            break

        else:
            print("Opção inválida! Tente novamente.")
