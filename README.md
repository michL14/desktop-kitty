# Petit Chat

Un compagnon de bureau macOS autonome, illustré avec les poses fournies pour le chat.

## Installation et lancement

Prérequis : macOS 13 ou ultérieur, Git, ainsi que Xcode ou les outils en ligne de commande Xcode. Pour installer ces derniers, exécute :

```sh
xcode-select --install
```

Une fois le dépôt publié, clone-le en remplaçant `<URL_DU_DEPOT>` par son adresse, puis construis et lance l'application :

```sh
git clone <URL_DU_DEPOT> petit-chat
cd petit-chat
make run
```

Le projet construit `build/Petit Chat.app` et l'ouvre. Au premier lancement, autorise l'accès à **Accessibilité** pour que le chat puisse repérer le Dock, puis l'accès à **Calendriers** si tu souhaites utiliser les rappels. Si une ancienne version tourne déjà, quitte-la avant de relancer. Pour fermer l'application, clic secondaire sur son icône dans le Dock, puis **Quitter**, ou utiliser **Petit Chat > Quitter Petit Chat** dans la barre des menus.

### Si macOS refuse le lancement

La construction signe localement l'application assemblée et vérifie sa signature avant de l'ouvrir. Cette signature ne constitue pas une notarisation Apple.

Si une ancienne version échoue avec `Launch failed` ou `Launchd job spawn failed`, récupère la dernière version du projet, quitte toute instance ouverte, puis reconstruis :

```sh
make clean
make run
```

Si le problème persiste, conserve le message complet et vérifie la version de macOS avec `sw_vers`. Les autorisations Accessibilité et Calendriers peuvent devoir être renouvelées après la reconstruction.

## Personnaliser les images

Les images se trouvent dans [`Sources/PetitChat/Resources/`](Sources/PetitChat/Resources/). Remplace les fichiers PNG en conservant leurs noms et, de préférence, un fond transparent :

- `gait1.png` à `gait6.png` : les six poses successives de marche ;
- `jump.png` : le saut ;
- `sit.png` : la position assise ;
- `sleep-zzz.png` : le sommeil ;
- `curious.png` : la pose curieuse ;
- `meeting.png` : les rappels de réunion.

Pour une marche fluide, utilise des poses de dimensions et de cadrage similaires. Après toute modification, quitte l'application puis relance `make run` pour reconstruire les ressources.

## Fonctionnement

Le chat marche au bas de l'écran principal, saute sur le Dock, le traverse plus rapidement par-dessus puis saute de l'autre côté. Il s'assoit régulièrement à des moments aléatoires et dort au moins cinq minutes à côté du Dock, puis se réveille et repart. Ses six poses de marche défilent au rythme de ses déplacements. Le chat endormi affiche ses « Zzzz » et vibre légèrement au contact ; trois passages distincts de la souris sur lui le réveillent et il s'assoit. La position de la souris n'est lue que pendant son sommeil. Il ne capte aucun clic ni mouvement de souris et ne peut pas être déplacé manuellement.

## Rappels d'agenda

Synchronise ton compte Google dans **Réglages Système > Comptes Internet**, avec l'option Calendriers activée. Au lancement, autorise l'accès à Calendrier puis sélectionne **uniquement l'agenda voulu** dans la liste ; son compte et son nom apparaissent ensuite dans le menu Petit Chat. L'option **Choisir l'agenda…** permet de le modifier. Si l'agenda sélectionné disparaît, l'application ne choisit pas automatiquement un autre agenda.

Pour chaque événement non annulé de l'agenda sélectionné, le chat affiche « Réunion dans 10 min ! » pendant une minute, puis s'assoit brièvement et reprend son activité. Il affiche ensuite « Réunion dans 5 min ! » pendant les cinq minutes qui précèdent le début. Son sommeil est mis en pause pendant les rappels puis reprend. Si plusieurs rappels se chevauchent, celui à cinq minutes est prioritaire. Cela inclut les événements sur toute la journée ; Calendrier macOS ne distingue pas systématiquement les réunions des autres événements. Petit Chat doit rester ouvert pour afficher les rappels.

macOS demande un accès aux calendriers pour l'application ; Petit Chat ne lit les événements que de l'agenda explicitement sélectionné. Une reconstruction peut nécessiter de retirer puis de réajouter l'application dans les réglages de confidentialité Accessibilité et Calendriers.

Pour connaître les limites du Dock, l'application demande l'autorisation **Accessibilité** dans Réglages Système > Confidentialité et sécurité. Cette autorisation n'est pas nécessaire pour laisser passer la souris. Si elle est refusée ou si le Dock ne peut pas être localisé, le chat est masqué plutôt que de risquer de marcher dedans ; l'état est visible dans le menu Petit Chat. Une modification de l'autorisation est détectée automatiquement.

Le prototype utilise la géométrie accessible du Dock. Selon les réglages macOS, notamment un Dock latéral, masqué automatiquement ou sur un autre écran, cette géométrie peut ne pas être disponible. Si le Dock bloque une extrémité de l'écran, le chat fait demi-tour au lieu de tenter de le traverser.

## Développement

`make test` exécute les tests du mouvement. `Sources/ChatCore` contient les règles de déplacement ; `Sources/PetitChat/Resources` contient les poses sur fond transparent.
