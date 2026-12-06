<div align="center">
<h1>🖱️ First 2D Game</h1>
<p><b>Un jeu 2D où la souris sert de <i>« plateforme »</i></b></p>
<p>
<img src="https://img.shields.io/badge/Godot-2D-478CBF?style=for-the-badge&logo=godotengine&logoColor=white" alt="Godot 2D">
<img src="https://img.shields.io/badge/Vue-3%2F4-8E6BBF?style=for-the-badge" alt="Vue 3/4">
<img src="https://img.shields.io/badge/Monde-semi--ouvert-4C9F70?style=for-the-badge" alt="Monde semi-ouvert">
<img src="https://img.shields.io/badge/Roadmap-5%2F16-E0A030?style=for-the-badge" alt="Roadmap 5/16">
</p>
<p> <code>Farm</code> · <code>PvE</code> · <code>Quêtes</code> · <code>Vue 3/4 2D (fausse isométrique)</code></p>
</div>

---

## 🎮 Le jeu

C'est un **jeu monde ouvert** où on peut **contrôler certaines parties du décor** avec notre **souris**.

Des quêtes sont **données** par les **PNJ** pour suivre la **quête principale**, mais on peut aussi aller **farm les métiers** pour gagner de **l'argent** et pouvoir **améliorer** son ***stuff, sa maison, ses outils***.

> [!TIP]
> **La souris, c'est le cœur du gameplay**
> - 🧗 Un obstacle peut **s'accrocher / suivre** le curseur et nous permettre **d'avancer** dans les niveaux
> - ✋ Elle peut servir à **grab** et **récupérer** des objets
> - 🚪 Elle peut **débloquer** des **passages bloqués**

![Presentation](img/inventaire.gif)
\
*(Inventaire basique)*

![Marche longue personnage](img/marche-ok.gif)
\
*(Marche/sprint et collecte d'un objet)*


## 🔁 Qu'est-ce que le joueur fait 80 % du temps ?

Il fait la **quête principale** en suivant les quêtes données par les PNJ, ou il **améliore ses métiers**.

```mermaid
flowchart LR
    A["⛏️ Farmer<br/>métiers / mobs"] --> B["💰 Argent + XP"]
    B --> C["⬆️ Améliorations"]
    C --> D["🔥 Farmer mieux"]
    C --> E["📜 Avancer dans la quête"]
    D --> A
```

---

## ⚒️ Métiers & Economie

L'économie du jeu vient principalement des **métiers** :

| ⛏️ Minage | 🪓 Bûcheronnage | 🎣 Pêche |
|:---:|:---:|:---:|

- 📦 En farmant on peut **récolter des items** qui sont **vendables**
- ✨ À **chaque** item récolté le joueur reçoit de **l'XP** qui lui permet de **monter en niveau** de métier

**Que peut-on acheter avec l'argent ?**

| Achat | Détails |
|:--|:--|
| ⬆️ **Améliorations** | *stuff, outils* |
| ⚡ **Boost** | *Jump, Speed, Shield* |
| 👒 **Skin** | *tenues, chapeau, skin d'outils* |
| 🏠 **Maison** | *améliorer sa maison* |

## 🏠 La maison

La maison sert à ***stocker***, ***crafter*** des objets ou ***changer de tenue***.

---

## ⚔️ Combat

La partie combat est **uniquement** contre les **mobs**, pour farmer de la **nourriture**.

## 💚 Stamina & Nourriture

**La stamina**

| Quand | Effet |
|:--|:--|
| ⚔️ **Chaque attaque** | la stamina **descend** |
| 🏃 Le joueur **court** | la stamina **descend** aussi |
| 🚫 Elle **tombe à 0** | le joueur **ne peut plus attaquer** et il peut seulement **marcher** |
| ⏳ **Au bout de 5 sec** | elle **remonte automatiquement** |

**La nourriture** n'est **pas indispensable**, elle sert uniquement à **remonter la stamina** ou la **vie**, cela **dépend** de la nourriture.

## ⚡ Boost

*(Obtenable dans la boutique du PNJ)*

| Boost | Effet | Durée |
|:--|:--|:--:|
| 🦘 **Jump boost** | Améliore le saut du joueur considérablement | `3 sec` |
| 💨 **Speed boost** | Améliore la vitesse du joueur considérablement | `5 sec` |
| 🛡️ **Shield** | Protège le joueur des prochains dégâts | `3 dégâts` |

---

## 🎨 Gameplay design / style

Le jeu est en **vue 3/4** et les sprites sont en **Outlineless Top-Down**.

Tous les détails du gameplay design sont [ici](<Gameplay design.md>).

## 🗺️ Roadmap

`█████░░░░░░░░░░░` **5 / 16**

- [x] **Player**, mouvement and collision
- [X] Faire les **sprites** du joueur, map, objet
- [X] Ajouter un **inventaire** 4 Hauteur x 3 Longueur
- [X] ~Ajouter les **animations du player** (*en action, IDLE, au combat, ramasser/utiliser un objet*)
- [X] Ajouter un **shader personnaliser** qui *blur autour du perso* mais qui le *suis en meme temps* avec un effet un peu de flamme sur le inner du shader 
- [ ] Ajouter la **souris** "plateforme" (*obstacle qui s'accroche/suit le curseur, grab des objets, débloquer des passages*)
- [ ] Ajouter un **système de stockage**
- [ ] Ajouter un système de **nourriture, vie, stamina**
- [ ] Ajouter des **objets interactibles** (*porte, volets, canne à pêche*)
- [ ] Ajouter un **PNJ** avec des *quêtes, récompenses, trade*
- [ ] Ajouter les **métiers** (*minage, bûcheronnage, pêche*) avec **XP** et niveaux
- [ ] Ajouter le **combat** et les **mobs** (*drop de nourriture*)
- [ ] Ajouter **l'argent** et la **vente** des items récoltés
- [ ] Ajouter la **boutique du PNJ** (*améliorations, boost, skin*)
- [ ] Ajouter les **boosts** (*Jump, Speed, Shield*)
- [ ] Ajouter la **maison** (*stocker, crafter, changer de tenue, améliorer*)

---

<div align="center">
<p><i>Farmer → améliorer → farmer mieux</i> 🖱️</p>
</div>
