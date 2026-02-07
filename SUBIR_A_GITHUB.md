# Subir el proyecto a GitHub

El repositorio Git ya está inicializado y el primer commit está hecho. Para subirlo a GitHub:

## 1. Crear el repositorio en GitHub

1. Entra en **https://github.com/new**
2. **Repository name:** por ejemplo `RecomendadorPelis` (o el nombre que quieras)
3. Descripción opcional: "App web de recomendación de películas con FastAPI, React y PostgreSQL+pgvector"
4. Elige **Public** (o Private si lo prefieres)
5. **No** marques "Add a README", "Add .gitignore" ni "Choose a license" (ya están en el proyecto)
6. Pulsa **Create repository**

## 2. Conectar y subir

En la terminal, desde la raíz del proyecto (`RecomendadorPelis`), ejecuta (sustituye `TU_USUARIO` por tu usuario de GitHub):

```bash
git remote add origin https://github.com/TU_USUARIO/RecomendadorPelis.git
git branch -M main
git push -u origin main
```

Si usas **SSH** en lugar de HTTPS:

```bash
git remote add origin git@github.com:TU_USUARIO/RecomendadorPelis.git
git branch -M main
git push -u origin main
```

Si GitHub te pide autenticación:
- Con HTTPS: usa un **Personal Access Token** (Settings → Developer settings → Personal access tokens) como contraseña
- Con SSH: asegúrate de tener la clave SSH añadida en GitHub (Settings → SSH and GPG keys)

## 3. Comprobar

Abre en el navegador la URL del repositorio (ej. `https://github.com/TU_USUARIO/RecomendadorPelis`) y verifica que aparecen todos los archivos.
