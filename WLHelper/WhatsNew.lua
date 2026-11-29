-- WhatsNew.lua: generated from CHANGELOG.md by the release (make_whatsnew.py; do not edit by hand).
-- Per version: v, date, items = { { s = "add"|"chg"|"fix", fr = { title, text }, en = { title, text } } }
local _, ns = ...
ns.WHATSNEW = {
  { v = "1.0.0-beta.223", date = "2026-11-29", items = {
    { s = "fix", fr = { "Les rapports automatiques ne s'affichent plus dans le chat.", "Les parcours de donjon, les mesures de mémoire et les erreurs partent toujours en silence : plus de « Merci ! Ton rapport est parti... » à chaque sortie de donjon. Seuls les rapports que tu écris (bug, idée, erreur de quête) te remercient encore." }, en = { "Automatic reports (dungeon runs, memory, errors) no longer print a line in chat; only the reports you write still thank you.", "" } },
    { s = "chg", fr = { "Les parcours de donjon partiels sont marqués.", "Le rapport d'un donjon dit combien de boss du guide sont tombés (« 2/14 ») et ajoute « PARTIAL » sous la moitié : une EMP run des Profondeurs de Rochenoire n'est jamais lue comme l'ordre du donjon." }, en = { "Dungeon run reports say how many of the guide's bosses died and mark partial runs (an Emperor run of Blackrock Depths).", "" } },
  } },
  { v = "1.0.0-beta.222", date = "2026-11-25", items = {
    { s = "fix", fr = { "An Earnest Proposition sous son numéro Forever 84160.", "Forever lui donne un autre numéro pour certaines classes : il est maintenant connu d'avance, et la quête compte aussi une fois rendue (rapport envoyé depuis le jeu)." }, en = { "An Earnest Proposition under Forever's number 84160 is known in advance, and counts once turned in.", "" } },
  } },
  { v = "1.0.0-beta.221", date = "2026-11-25", items = {
    { s = "add", fr = { "Sacs : une catégorie « Anciennes quêtes (peu d'XP) ».", "Les objets d'une quête grise pour toi que tu n'as jamais faite (Investigate the Alchemist Shop, The Corrupter...) y sont listés, décochés : coche ceux que tu ne feras jamais. Les objets qui lancent une quête grise y vont aussi ; ceux d'une quête de ton niveau restent gardés." }, en = { "Bags", "A new \"Old quests (little XP)\" group lists, unticked, the items of grey quests you never did, and items that start one." } },
  } },
  { v = "1.0.0-beta.220", date = "2026-11-25", items = {
    { s = "fix", fr = { "Sacs : un objet qu'une de tes quêtes pas encore faites demande n'est plus listé.", "Le Sceau d'ascension sans ornement (pour la clé du Pic Rochenoire supérieur) apparaissait sous « À vérifier » avec « Peut servir à une quête suivante » : il est maintenant gardé, sans être proposé." }, en = { "Bags", "An item a quest of yours not done yet needs (the Unadorned Seal of Ascension, for the Upper Blackrock Spire key) is no longer listed." } },
  } },
  { v = "1.0.0-beta.219", date = "2026-11-25", items = {
    { s = "fix", fr = { "Sacs : les objets de réputation ne sont plus proposés à la destruction.", "Un objet qu'une quête répétable de ta faction demande encore et encore (les Pierres du Fléau de l'Aube d'argent, par exemple) n'apparaît plus dans la liste." }, en = { "Bags", "Items a repeatable quest of yours keeps asking for (the Argent Dawn's Scourgestones) are no longer listed to destroy." } },
  } },
  { v = "1.0.0-beta.218", date = "2026-11-24", items = {
    { s = "fix", fr = { "La quête répétable des granules se rend toute seule.", "« More Unstable Magic » (Nuara Tremorhoof, Archmage Celindra) est une quête à part, avec son propre numéro : seule la première, « Unstable Magic », était prise et rendue automatiquement. Les deux le sont maintenant, tant que tu as des granules." }, en = { "The repeatable \"More Unstable Magic\" is taken and handed in automatically too, not only the first \"Unstable Magic\".", "" } },
  } },
  { v = "1.0.0-beta.217", date = "2026-11-23", items = {
    { s = "fix", fr = { "Le n°1 de ta liste BiS a son badge même si ton objet n'est pas dans la liste.", "Quand l'objet porté n'était pas classé par Naowh, notre score décidait seul et pouvait refuser le badge au meilleur objet de la liste (l'Arcanoweave Cloak chez le marchand, face à une Deep Woodlands Cloak). Le n°1 de la liste passe maintenant devant, et l'infobulle dit « Liste BiS de Naowh : n°1, ton objet n'y est pas »." }, en = { "The BiS list's #1 gets its arrow even when the worn item is not in the list (Arcanoweave Cloak over a Deep Woodlands Cloak).", "" } },
  } },
  { v = "1.0.0-beta.216", date = "2026-11-23", items = {
    { s = "fix", fr = { "Sacs dit quand LibForeverData est désactivé.", "Sans cette bibliothèque, la fenêtre ne sait pas quelle quête utilise quel objet : elle ne liste plus rien et dit de l'activer dans la liste des addons, au lieu de proposer des objets au hasard." }, en = { "The Bags window says when LibForeverData is turned off instead of listing items it cannot judge.", "" } },
    { s = "fix", fr = { "Omokk's Head et Warosh's Scroll sont reliés à la quête Urok Doomhowl", ". Une fois la quête rendue, Sacs les propose." }, en = { "Omokk's Head and Warosh's Scroll are tied to \"Urok Doomhowl\": offered once it is turned in.", "" } },
  } },
  { v = "1.0.0-beta.215", date = "2026-11-23", items = {
    { s = "fix", fr = { "Sacs ne propose plus de jeter un objet qu'aucune quête connue n'utilise.", "La liste « À détruire toi-même » mettait des objets que nos données ne savent pas relier à une quête : le Unadorned Seal of Ascension (la clé du pic Rochenoire supérieur), Omokk's Head et Warosh's Scroll (Urok Doomhowl), les Deadwood Tribal Beads (monnaie des furbolgs Barkskin). Ne pas les connaître ne veut pas dire qu'ils sont inutiles : ils ne sont plus listés. Seuls restent les objets d'une quête rendue, et ceux d'une quête d'une autre faction ou classe." }, en = { "The Bags window no longer lists items no known quest uses (the Upper Blackrock Spire seal, Omokk's Head, Warosh's Scroll, the Barkskin beads): unknown is not useless.", "" } },
  } },
  { v = "1.0.0-beta.214", date = "2026-11-23", items = {
    { s = "chg", fr = { "Les objectifs de farm vont sur la zone bleue du jeu, avec un point fixe.", "Le guide ne calcule plus ses propres zones de farm : elles ne collaient pas aux zones bleues de la carte et leur point te suivait à chaque pas. Le GPS va maintenant sur la zone de quête du jeu (la zone bleue), sinon sur le point de l'objectif dans nos données, et ce point ne bouge plus pendant que tu farmes. Les contours en pointillés et l'étiquette « Dans la zone » sont retirés." }, en = { "Farm objectives use the game's blue quest area as one fixed point, as other guides do: our own outlines and the spot that followed you are gone.", "" } },
  } },
  { v = "1.0.0-beta.213", date = "2026-11-23", items = {
    { s = "fix", fr = { "Plus de repère toutes les secondes dans une zone de farm.", "Dans la zone, le point du guide suit tes pas : WL Helper redemandait un repère à Naowh Forever à chaque mouvement (« Waypoint for Unseen Servant » en boucle dans le chat) et le GPS le suivait comme un repère posé par toi. Le repère reste maintenant en place tant que tu restes à moins de 60 m, et le GPS ne le prend plus pour le tien." }, en = { "No more waypoint every second in a farm area", "The guide's map pin stays put while its spot moves less than 60 yards, and a pin placed through Naowh Forever is no longer followed as a \"Map pin\"." } },
  } },
  { v = "1.0.0-beta.212", date = "2026-11-23", items = {
    { s = "chg", fr = { "Unstable Magic se prend et se rend toute seule.", "La quête répétable des Mote of Unstable Magic (Nuara Tremorhoof pour la Horde, Archmage Celindra pour l'Alliance) est prise, rendue et reprise sans un clic, même si son guide n'est pas coché. Parle au PNJ avec tes Motes dans les sacs : ça tourne tant que tu en as assez. Ce sont les mêmes réglages que les quêtes du guide (Réglages > Quêtes et donjons > Quêtes du guide) ; garde Maj enfoncée pour le faire à la main." }, en = { "Unstable Magic (Mote of Unstable Magic) is taken and handed in by itself, again and again while you have the motes, with the guide quests' switches; hold Shift to do it by hand.", "" } },
  } },
  { v = "1.0.0-beta.211", date = "2026-11-23", items = {
    { s = "fix", fr = { "T0.5 du mage : la dernière quête dit quoi apporter.", "Saving the Best for Last demande la Magister's Crown et les Magister's Robes (vérifié sur Wowhead WoW Forever). Les deux sont liées au ramassage : la couronne tombe sur Darkmaster Gandling à Scholomance (environ 12 %), la robe sur General Drakkisath au pic Rochenoire supérieur (environ 10 %). Le guide te dit de les garder de n'importe quel passage." }, en = { "Mage Dungeon Set 2", "Saving the Best for Last now lists Magister's Crown (Darkmaster Gandling) and Magister's Robes (General Drakkisath), both bind on pickup." } },
    { s = "fix", fr = { "Rapport de mémoire plus juste.", "À côté du temps le plus lent, il donne maintenant la moyenne : une seule ouverture de carte lente, comme la première après un écran de chargement, ne fait plus croire que la carte est lente." }, en = { "Memory report", "The average time is shown beside the slowest one." } },
  } },
  { v = "1.0.0-beta.210", date = "2026-11-23", items = {
    { s = "fix", fr = { "La flèche ne vise plus un point quand tu es déjà au milieu des monstres.", "Les échantillons de venin de Silithus (T0.5, An Earnest Proposition) se farment maintenant sur une zone de six camps de scorpides, et non plus sur un seul point. Dans un camp, la flèche te dit « Dans la zone » ; ailleurs, elle t'envoie au camp le plus proche. Même chose pour quelques autres quêtes de farm : les chauves-souris et les chiens de la peste des Maleterres de l'Est, les Swamp Talkers du marais des Chagrins, les Azsharite Formations d'Azshara et les yétis d'Hivernale." }, en = { "Farming objectives", "Silithus Venom Samples and a few other kill or loot quests now use a zone of camps; in a camp the arrow says \"In the area\" instead of pointing at one spot." } },
  } },
  { v = "1.0.0-beta.209", date = "2026-11-23", items = {
    { s = "fix", fr = { "Flèche du guide coupée : plus de flèche « Repère sur la carte » qui revient quand même.", "Quand tu coupes la flèche du guide, il pose à la place le repère de carte du jeu. WL Helper le prenait pour un repère posé par toi et relançait une flèche dessus. Le guide ne fait donc plus réapparaître de flèche une fois que tu l'as coupée." }, en = { "Guide arrow switched off", "The guide's own map pin no longer starts a \"Map pin\" arrow." } },
  } },
}
