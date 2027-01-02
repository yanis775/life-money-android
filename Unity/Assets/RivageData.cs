using UnityEngine;
using System.Collections.Generic;

public sealed partial class RivageDemo {
    static Vector3 P(float x,float z) => new Vector3(x,.10f,-z);
    class Job {
        public string kind,title;
        public Vector3 start,end;
        public int pay;
        public float wait;
        public Job(string k,string t,int amount,float x,float z,float dx=0,float dz=0){
            kind=k;title=t;pay=amount;start=P(x,z);end=P(dx,dz);
        }
    }
    readonly Job[] jobs={
        new Job("lawn","Jardinage",110,-19,26),
        new Job("furniture","Montage de meuble",140,19,26),
        new Job("wash","Lavage automobile",90,17,-23),
        new Job("delivery","Livraison de colis",125,-17,-24,-15,47),
        new Job("moving","Déménagement",170,18,46,29,49),
        new Job("furniture","Étagère · Menuiserie Nord",165,-125,-92),
        new Job("moving","Déménagement · Pins",235,-88,-118,-56,-119),
        new Job("delivery","Colis · Gare Nord",155,-40,-126,21,-103),
        new Job("harvest","Récolte de pommes · Verger Nord",115,26,-128),
        new Job("furniture","Étagère · Hauts du port",165,89,-121),
        new Job("delivery","Colis · Messagerie Est",155,125,-89,103,-14),
        new Job("recycle","Collecte de déchets · Quai Est",105,128,-42),
        new Job("moving","Déménagement · Terrasses",235,122,8,121,37),
        new Job("harvest","Récolte de pommes · Vergers Est",115,128,73),
        new Job("furniture","Étagère · Atelier Sud-Est",165,124,117),
        new Job("delivery","Colis · Port Sud",155,80,121,15,104),
        new Job("moving","Déménagement · Villas Sud",235,41,127,7,122),
        new Job("recycle","Collecte de déchets · Jardin Sud",105,-25,124),
        new Job("harvest","Récolte de pommes · Verger Ouest",115,-77,122),
        new Job("delivery","Colis · Entrepôt Ouest",155,-123,118,-103,26),
        new Job("furniture","Étagère · Ébénisterie",165,-128,67),
        new Job("moving","Déménagement · Coteaux",235,-124,24,-124,-6),
        new Job("recycle","Collecte de déchets · Promenade",105,-127,-54),
        new Job("delivery","Colis · Café des Jardins",155,-68,18,-23,7),
        new Job("delivery","Colis · Marché du Rivage",155,68,20,89,61),
        new Job("furniture","Étagère · Atelier Rivage",165,24,71),
        new Job("recycle","Collecte de déchets · Parc du Lac",105,57,75),
        new Job("moving","Déménagement · Résidences Ouest",235,-67,67,-36,77),
        new Job("delivery","Colis · Tour des Pins",155,74,-58,17,-68),
        new Job("harvest","Récolte de pommes · Jardins du centre",115,-24,-54),
        new Job("recycle","Collecte de déchets · Parc Ouest",105,-86,-23),
        new Job("furniture","Étagère · Belvédère",165,-69,-58),
        new Job("moving","Déménagement · Falaise",235,64,-34,27,-37),
    };
    static readonly string[] NAMES={"Rivage 1.0","Azalée 1.4","Silex 1.8","Orion GT","Nordik SUV","Mistral V6","Atlas RS","Aurore Turbo","Nébula GT","Éclipse V12","Horizon X","Apex R"};
    static readonly int[] CAR_PRICES={1600,3600,6400,10500,16000,22000,35000,55000,85000,125000,190000,290000};
    static readonly int[] HORSEPOWER={60,85,110,145,185,235,300,390,490,620,790,1000};
    static readonly float[] TOP_SPEED={12.0f,13.8f,15.8f,17.8f,20.0f,22.0f,24.3f,26.8f,29.3f,32.0f,35.0f,38.0f};
    static readonly float[] ACCELERATION={8.0f,9.5f,11.0f,12.5f,14.0f,16.0f,18.3f,20.8f,23.5f,26.5f,30.0f,34.0f};
    static readonly float[] FUEL_RATE={0.01f,0.011f,0.012f,0.013f,0.014f,0.015f,0.016f,0.018f,0.02f,0.022f,0.024f,0.026f};
    static readonly string[] GARAGE_NAMES={"Place du concessionnaire","Garage des Tilleuls","Garage du Canal","Showroom Prestige"};
    static readonly int[] GARAGE_PRICES={0,5500,19000,65000};
    static readonly int[] GARAGE_CAPACITIES={1,3,4,6};
    static readonly string[] COMPANIES={"Solaria (énergie)","Novatech (technologie)","Terra (industrie)"};
    static readonly string[] IDENTITIES={"Rivage • studio","Les Jardins • appartement","Belvédère • maison","Résidence Horizon • immeuble","Centre-Ville • commerce","Tour Atlas • bureaux"};
    static readonly int[] PRICES={6500,18000,45000,95000,190000,350000};
    static readonly int[] RENTS={180,420,1050,2200,4600,8400};
    static readonly string[] ITEMS={"Ordinateur","Appareil photo","Montre","Tableau de maître","Diamant bleu","Montre en or"};
    static readonly int[] VALUE={230,175,125,1250,950,700};
    static readonly int[] COST={350,750,1400,2400,4000};
    static readonly Vector3[] SLOT_POSITIONS={P(12,14),P(-33,-10),P(-29,-10),P(-25,-10),P(23,-10),P(27,-10),P(31,-10),P(35,-10),P(50,26),P(54,26),P(58,26),P(62,26),P(66,26),P(70,26)};
    static readonly Vector3[] GARAGE_CENTERS={P(12,9),P(-29,-10),P(29,-10),P(60,26)};
    static readonly Vector3[] BUYERS={P(37,20),P(-47,73),P(91,-64)};
}
