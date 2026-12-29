.pragma library

// Pure JS utilities for AppLauncher:
// - Emoji Picker (PT-BR + EN keywords)
// - Unit Converter (length, mass, temperature, volume, data, time, speed, area — no currency)
// - Color Converter (#RGB, #RRGGBB, rgb(), hsl())
// - Date & Timestamp Converter (unix timestamp, relative days/weeks, countdown)

var EMOJI_CATALOG = [
    // Expressions & Reactions
    { e: "😀", n: "Grinning Face", k: "smile happy feliz sorriso alegria" },
    { e: "😂", n: "Face with Tears of Joy", k: "laugh lol haha riso gargalhada engraçado" },
    { e: "🤣", n: "Rolling on the Floor Laughing", k: "rofl lol haha kkk riso" },
    { e: "😊", n: "Smiling Face", k: "blush happy feliz sorriso fofo" },
    { e: "😍", n: "Heart Eyes", k: "love apaixonado amor lindo" },
    { e: "🥰", n: "Smiling Face with Hearts", k: "love adore carinho amor" },
    { e: "😘", n: "Face Blowing a Kiss", k: "kiss beijo amor" },
    { e: "😎", n: "Smiling Face with Sunglasses", k: "cool legal oculos top" },
    { e: "🤔", n: "Thinking Face", k: "think hmm duvida pensando" },
    { e: "🤯", n: "Exploding Head", k: "mindblown wow chocado mente explodindo" },
    { e: "🥳", n: "Partying Face", k: "party festa comemorar parabens" },
    { e: "😢", n: "Crying Face", k: "sad cry triste chorando" },
    { e: "😭", n: "Loudly Crying Face", k: "sob cry chorando triste" },
    { e: "😡", n: "Pouting Face", k: "angry mad raiva bravo" },
    { e: "😱", n: "Face Screaming in Fear", k: "shock fear susto medo" },
    { e: "😴", n: "Sleeping Face", k: "sleep zzz sono dormir" },
    { e: "🤒", n: "Face with Thermometer", k: "sick doente febre" },
    { e: "😇", n: "Smiling Face with Halo", k: "angel anjo santo" },
    { e: "😈", n: "Smiling Face with Horns", k: "devil diabo malandro" },
    { e: "🫠", n: "Melting Face", k: "melt derretendo calor" },
    { e: "🫡", n: "Saluting Face", k: "salute respeito continencia" },
    { e: "👀", n: "Eyes", k: "look watch olhos olhando" },
    { e: "💀", n: "Skull", k: "dead caveira morto" },
    { e: "🤡", n: "Clown Face", k: "clown palhaco" },
    { e: "👻", n: "Ghost", k: "ghost fantasma" },
    { e: "🤖", n: "Robot", k: "robot bot ai robo" },
    // Gestures & People
    { e: "👍", n: "Thumbs Up", k: "ok yes like joinha sim bom" },
    { e: "👎", n: "Thumbs Down", k: "no dislike nao ruim" },
    { e: "👏", n: "Clapping Hands", k: "clap bravo palmas parabens" },
    { e: "🙌", n: "Raising Hands", k: "hooray yay comemorar" },
    { e: "🙏", n: "Folded Hands", k: "please thanks obrigado por favor amem" },
    { e: "🤝", n: "Handshake", k: "deal acordo parceria" },
    { e: "✌️", n: "Victory Hand", k: "peace paz vitoria" },
    { e: "🤞", n: "Crossed Fingers", k: "luck sorte torcendo" },
    { e: "👌", n: "OK Hand", k: "ok perfeito certo" },
    { e: "💪", n: "Flexed Biceps", k: "strong forca treino academia" },
    { e: "👋", n: "Waving Hand", k: "hello hi bye oi tchau" },
    { e: "🧠", n: "Brain", k: "brain cerebro ideia inteligente" },
    // Hearts & Symbols
    { e: "❤️", n: "Red Heart", k: "heart love amor coracao vermelho" },
    { e: "🧡", n: "Orange Heart", k: "heart coracao laranja" },
    { e: "💛", n: "Yellow Heart", k: "heart coracao amarelo" },
    { e: "💚", n: "Green Heart", k: "heart coracao verde" },
    { e: "💙", n: "Blue Heart", k: "heart coracao azul" },
    { e: "💜", n: "Purple Heart", k: "heart coracao roxo" },
    { e: "🖤", n: "Black Heart", k: "heart coracao preto" },
    { e: "🤍", n: "White Heart", k: "heart coracao branco" },
    { e: "💔", n: "Broken Heart", k: "heartbreak coracao partido" },
    { e: "✨", n: "Sparkles", k: "sparkle magic brilho novo feat" },
    { e: "🔥", n: "Fire", k: "fire hot lit fogo quente top" },
    { e: "⚡", n: "High Voltage", k: "zap lightning fast raio rapido perf" },
    { e: "💥", n: "Collision", k: "boom bang explosao" },
    { e: "💯", n: "Hundred Points", k: "100 perfect perfeito cem" },
    { e: "⭐", n: "Star", k: "star estrela favorito" },
    { e: "🌟", n: "Glowing Star", k: "star brilhante destaque" },
    { e: "🎉", n: "Party Popper", k: "tada party festa comemoracao" },
    { e: "🎊", n: "Confetti Ball", k: "confetti festa" },
    { e: "🏆", n: "Trophy", k: "win prize trofeu vencedor" },
    { e: "🎯", n: "Bullseye", k: "target goal alvo foco meta" },
    // Status & Dev
    { e: "✅", n: "Check Mark Button", k: "check done ok certo concluido sim" },
    { e: "❌", n: "Cross Mark", k: "x error wrong erro nao cancelar" },
    { e: "⚠️", n: "Warning", k: "warn alert aviso alerta cuidado" },
    { e: "🚫", n: "Prohibited", k: "no ban proibido bloqueado" },
    { e: "ℹ️", n: "Information", k: "info informacao" },
    { e: "❓", n: "Question Mark", k: "question pergunta duvida" },
    { e: "❗", n: "Exclamation Mark", k: "important importante atencao" },
    { e: "🚀", n: "Rocket", k: "rocket launch deploy foguete rapido" },
    { e: "🐛", n: "Bug", k: "bug fix inseto erro" },
    { e: "🔧", n: "Wrench", k: "tool fix config ferramenta ajuste" },
    { e: "🔨", n: "Hammer", k: "build martelo construir" },
    { e: "⚙️", n: "Gear", k: "settings config engrenagem" },
    { e: "🔒", n: "Locked", k: "lock security cadeado seguro" },
    { e: "🔓", n: "Unlocked", k: "unlock aberto" },
    { e: "🔑", n: "Key", k: "key chave senha" },
    { e: "💡", n: "Light Bulb", k: "idea tip lampada ideia dica" },
    { e: "📝", n: "Memo", k: "note docs nota texto" },
    { e: "📌", n: "Pushpin", k: "pin fixar" },
    { e: "📎", n: "Paperclip", k: "attach anexo clipe" },
    { e: "📁", n: "File Folder", k: "folder pasta diretorio" },
    { e: "💻", n: "Laptop", k: "computer code dev pc computador" },
    { e: "🖥️", n: "Desktop Computer", k: "monitor tela desktop" },
    { e: "📱", n: "Mobile Phone", k: "phone celular smartphone" },
    { e: "🎧", n: "Headphone", k: "music audio fone musica" },
    { e: "🎵", n: "Musical Note", k: "music song musica nota" },
    { e: "🎮", n: "Video Game", k: "game gaming jogo controle" },
    { e: "📷", n: "Camera", k: "photo foto camera" },
    { e: "🎬", n: "Clapper Board", k: "video movie filme" },
    { e: "🔍", n: "Magnifying Glass", k: "search find buscar lupa" },
    { e: "🔔", n: "Bell", k: "notification sino alerta" },
    { e: "📅", n: "Calendar", k: "date calendar data calendario" },
    { e: "⏰", n: "Alarm Clock", k: "time alarm relogio hora" },
    { e: "⏳", n: "Hourglass", k: "wait loading ampulheta tempo" },
    { e: "💰", n: "Money Bag", k: "money cash dinheiro" },
    { e: "📦", n: "Package", k: "box package pacote entrega" },
    { e: "🗑️", n: "Wastebasket", k: "trash delete lixo apagar" },
    // Nature & Food
    { e: "☀️", n: "Sun", k: "sun sunny sol dia claro" },
    { e: "🌙", n: "Crescent Moon", k: "moon night lua noite escuro" },
    { e: "☁️", n: "Cloud", k: "cloud nuvem" },
    { e: "🌧️", n: "Cloud with Rain", k: "rain chuva" },
    { e: "🌈", n: "Rainbow", k: "rainbow arco iris" },
    { e: "❄️", n: "Snowflake", k: "snow cold neve frio" },
    { e: "🌊", n: "Water Wave", k: "wave ocean onda mar" },
    { e: "🌱", n: "Seedling", k: "plant grow planta broto" },
    { e: "🌸", n: "Cherry Blossom", k: "flower flor cerejeira" },
    { e: "☕", n: "Hot Beverage", k: "coffee cafe cha" },
    { e: "🍕", n: "Pizza", k: "pizza comida food" },
    { e: "🍔", n: "Hamburger", k: "burger lanche comida" },
    { e: "🍺", n: "Beer Mug", k: "beer cerveja bebida" },
    { e: "🎂", n: "Birthday Cake", k: "cake birthday bolo aniversario" },
    // Arrows & Shapes
    { e: "➡️", n: "Right Arrow", k: "arrow right seta direita" },
    { e: "⬅️", n: "Left Arrow", k: "arrow left seta esquerda" },
    { e: "⬆️", n: "Up Arrow", k: "arrow up seta cima" },
    { e: "⬇️", n: "Down Arrow", k: "arrow down seta baixo" },
    { e: "🔄", n: "Counterclockwise Arrows", k: "refresh reload sync atualizar" },
    { e: "🟢", n: "Green Circle", k: "green online verde" },
    { e: "🟡", n: "Yellow Circle", k: "yellow amarelo" },
    { e: "🔴", n: "Red Circle", k: "red offline vermelho" },
    { e: "🔵", n: "Blue Circle", k: "blue azul" },
    { e: "🟣", n: "Purple Circle", k: "purple roxo" },
    { e: "🇧🇷", n: "Flag: Brazil", k: "brazil brasil br bandeira" },
    { e: "🇺🇸", n: "Flag: United States", k: "usa us eua bandeira" },
    { e: "🇯🇵", n: "Flag: Japan", k: "japan japao jp bandeira" }
];

function stripAccents(str) {
    if (!str)
        return "";
    return str.toLowerCase()
        .replace(/[áàâãä]/g, "a")
        .replace(/[éèêë]/g, "e")
        .replace(/[íìîï]/g, "i")
        .replace(/[óòôõö]/g, "o")
        .replace(/[úùûü]/g, "u")
        .replace(/ç/g, "c");
}

function searchEmojis(query) {
    var q = stripAccents((query || "").trim());
    var out = [];
    for (var i = 0; i < EMOJI_CATALOG.length && out.length < 20; i++) {
        var item = EMOJI_CATALOG[i];
        if (q.length === 0) {
            out.push(item);
        } else {
            var hay = stripAccents(item.n + " " + item.k);
            if (hay.indexOf(q) !== -1 || item.e === q)
                out.push(item);
        }
    }
    return out;
}

// ---------- UNIT CONVERTER (NO CURRENCY) ----------

var UNIT_DEFS = {
    // Length (base: meter)
    "mm": { cat: "length", f: 0.001, label: "mm" },
    "millimeter": { cat: "length", f: 0.001, label: "mm" },
    "millimeters": { cat: "length", f: 0.001, label: "mm" },
    "milimetro": { cat: "length", f: 0.001, label: "mm" },
    "milimetros": { cat: "length", f: 0.001, label: "mm" },
    "cm": { cat: "length", f: 0.01, label: "cm" },
    "centimeter": { cat: "length", f: 0.01, label: "cm" },
    "centimeters": { cat: "length", f: 0.01, label: "cm" },
    "centimetro": { cat: "length", f: 0.01, label: "cm" },
    "centimetros": { cat: "length", f: 0.01, label: "cm" },
    "m": { cat: "length", f: 1, label: "m" },
    "meter": { cat: "length", f: 1, label: "m" },
    "meters": { cat: "length", f: 1, label: "m" },
    "metro": { cat: "length", f: 1, label: "m" },
    "metros": { cat: "length", f: 1, label: "m" },
    "km": { cat: "length", f: 1000, label: "km" },
    "kilometer": { cat: "length", f: 1000, label: "km" },
    "kilometers": { cat: "length", f: 1000, label: "km" },
    "quilometro": { cat: "length", f: 1000, label: "km" },
    "quilometros": { cat: "length", f: 1000, label: "km" },
    "in": { cat: "length", f: 0.0254, label: "in" },
    "inch": { cat: "length", f: 0.0254, label: "in" },
    "inches": { cat: "length", f: 0.0254, label: "in" },
    "pol": { cat: "length", f: 0.0254, label: "in" },
    "polegada": { cat: "length", f: 0.0254, label: "in" },
    "polegadas": { cat: "length", f: 0.0254, label: "in" },
    "ft": { cat: "length", f: 0.3048, label: "ft" },
    "foot": { cat: "length", f: 0.3048, label: "ft" },
    "feet": { cat: "length", f: 0.3048, label: "ft" },
    "pe": { cat: "length", f: 0.3048, label: "ft" },
    "pes": { cat: "length", f: 0.3048, label: "ft" },
    "yd": { cat: "length", f: 0.9144, label: "yd" },
    "yard": { cat: "length", f: 0.9144, label: "yd" },
    "yards": { cat: "length", f: 0.9144, label: "yd" },
    "mi": { cat: "length", f: 1609.344, label: "mi" },
    "mile": { cat: "length", f: 1609.344, label: "mi" },
    "miles": { cat: "length", f: 1609.344, label: "mi" },
    "milha": { cat: "length", f: 1609.344, label: "mi" },
    "milhas": { cat: "length", f: 1609.344, label: "mi" },

    // Mass (base: gram)
    "mg": { cat: "mass", f: 0.001, label: "mg" },
    "g": { cat: "mass", f: 1, label: "g" },
    "gram": { cat: "mass", f: 1, label: "g" },
    "grams": { cat: "mass", f: 1, label: "g" },
    "grama": { cat: "mass", f: 1, label: "g" },
    "gramas": { cat: "mass", f: 1, label: "g" },
    "kg": { cat: "mass", f: 1000, label: "kg" },
    "kilogram": { cat: "mass", f: 1000, label: "kg" },
    "kilograms": { cat: "mass", f: 1000, label: "kg" },
    "quilo": { cat: "mass", f: 1000, label: "kg" },
    "quilos": { cat: "mass", f: 1000, label: "kg" },
    "t": { cat: "mass", f: 1000000, label: "t" },
    "ton": { cat: "mass", f: 1000000, label: "t" },
    "tons": { cat: "mass", f: 1000000, label: "t" },
    "tonelada": { cat: "mass", f: 1000000, label: "t" },
    "oz": { cat: "mass", f: 28.349523125, label: "oz" },
    "ounce": { cat: "mass", f: 28.349523125, label: "oz" },
    "ounces": { cat: "mass", f: 28.349523125, label: "oz" },
    "lb": { cat: "mass", f: 453.59237, label: "lb" },
    "lbs": { cat: "mass", f: 453.59237, label: "lb" },
    "pound": { cat: "mass", f: 453.59237, label: "lb" },
    "pounds": { cat: "mass", f: 453.59237, label: "lb" },
    "libra": { cat: "mass", f: 453.59237, label: "lb" },
    "libras": { cat: "mass", f: 453.59237, label: "lb" },

    // Temperature (special)
    "c": { cat: "temp", id: "c", label: "°C" },
    "celsius": { cat: "temp", id: "c", label: "°C" },
    "f": { cat: "temp", id: "f", label: "°F" },
    "fahrenheit": { cat: "temp", id: "f", label: "°F" },
    "k": { cat: "temp", id: "k", label: "K" },
    "kelvin": { cat: "temp", id: "k", label: "K" },

    // Volume (base: liter)
    "ml": { cat: "volume", f: 0.001, label: "mL" },
    "l": { cat: "volume", f: 1, label: "L" },
    "liter": { cat: "volume", f: 1, label: "L" },
    "liters": { cat: "volume", f: 1, label: "L" },
    "litro": { cat: "volume", f: 1, label: "L" },
    "litros": { cat: "volume", f: 1, label: "L" },
    "cup": { cat: "volume", f: 0.2365882365, label: "cup" },
    "cups": { cat: "volume", f: 0.2365882365, label: "cup" },
    "xicara": { cat: "volume", f: 0.2365882365, label: "cup" },
    "xicaras": { cat: "volume", f: 0.2365882365, label: "cup" },
    "pt": { cat: "volume", f: 0.473176473, label: "pt" },
    "pint": { cat: "volume", f: 0.473176473, label: "pt" },
    "gal": { cat: "volume", f: 3.785411784, label: "gal" },
    "gallon": { cat: "volume", f: 3.785411784, label: "gal" },
    "gallons": { cat: "volume", f: 3.785411784, label: "gal" },
    "galao": { cat: "volume", f: 3.785411784, label: "gal" },
    "floz": { cat: "volume", f: 0.0295735296, label: "fl oz" },

    // Data (base: byte)
    "bit": { cat: "data", f: 0.125, label: "bit" },
    "bits": { cat: "data", f: 0.125, label: "bit" },
    "byte": { cat: "data", f: 1, label: "B" },
    "bytes": { cat: "data", f: 1, label: "B" },
    "kb": { cat: "data", f: 1000, label: "KB" },
    "mb": { cat: "data", f: 1e6, label: "MB" },
    "gb": { cat: "data", f: 1e9, label: "GB" },
    "tb": { cat: "data", f: 1e12, label: "TB" },
    "pb": { cat: "data", f: 1e15, label: "PB" },
    "kib": { cat: "data", f: 1024, label: "KiB" },
    "mib": { cat: "data", f: 1048576, label: "MiB" },
    "gib": { cat: "data", f: 1073741824, label: "GiB" },
    "tib": { cat: "data", f: 1099511627776, label: "TiB" },

    // Time (base: second)
    "ms": { cat: "time", f: 0.001, label: "ms" },
    "s": { cat: "time", f: 1, label: "s" },
    "sec": { cat: "time", f: 1, label: "s" },
    "secs": { cat: "time", f: 1, label: "s" },
    "seg": { cat: "time", f: 1, label: "s" },
    "segundo": { cat: "time", f: 1, label: "s" },
    "segundos": { cat: "time", f: 1, label: "s" },
    "min": { cat: "time", f: 60, label: "min" },
    "mins": { cat: "time", f: 60, label: "min" },
    "minuto": { cat: "time", f: 60, label: "min" },
    "minutos": { cat: "time", f: 60, label: "min" },
    "h": { cat: "time", f: 3600, label: "h" },
    "hr": { cat: "time", f: 3600, label: "h" },
    "hrs": { cat: "time", f: 3600, label: "h" },
    "hour": { cat: "time", f: 3600, label: "h" },
    "hours": { cat: "time", f: 3600, label: "h" },
    "hora": { cat: "time", f: 3600, label: "h" },
    "horas": { cat: "time", f: 3600, label: "h" },
    "d": { cat: "time", f: 86400, label: "d" },
    "day": { cat: "time", f: 86400, label: "d" },
    "days": { cat: "time", f: 86400, label: "d" },
    "dia": { cat: "time", f: 86400, label: "d" },
    "dias": { cat: "time", f: 86400, label: "d" },
    "w": { cat: "time", f: 604800, label: "w" },
    "wk": { cat: "time", f: 604800, label: "w" },
    "week": { cat: "time", f: 604800, label: "w" },
    "weeks": { cat: "time", f: 604800, label: "w" },
    "semana": { cat: "time", f: 604800, label: "w" },
    "semanas": { cat: "time", f: 604800, label: "w" },
    "yr": { cat: "time", f: 31557600, label: "yr" },
    "year": { cat: "time", f: 31557600, label: "yr" },
    "years": { cat: "time", f: 31557600, label: "yr" },
    "ano": { cat: "time", f: 31557600, label: "yr" },
    "anos": { cat: "time", f: 31557600, label: "yr" },

    // Speed (base: m/s)
    "m/s": { cat: "speed", f: 1, label: "m/s" },
    "mps": { cat: "speed", f: 1, label: "m/s" },
    "km/h": { cat: "speed", f: 1 / 3.6, label: "km/h" },
    "kmh": { cat: "speed", f: 1 / 3.6, label: "km/h" },
    "kph": { cat: "speed", f: 1 / 3.6, label: "km/h" },
    "mph": { cat: "speed", f: 0.44704, label: "mph" },
    "kn": { cat: "speed", f: 0.514444, label: "kn" },
    "knot": { cat: "speed", f: 0.514444, label: "kn" },
    "knots": { cat: "speed", f: 0.514444, label: "kn" },

    // Area (base: m2)
    "mm2": { cat: "area", f: 1e-6, label: "mm²" },
    "cm2": { cat: "area", f: 1e-4, label: "cm²" },
    "m2": { cat: "area", f: 1, label: "m²" },
    "km2": { cat: "area", f: 1e6, label: "km²" },
    "ha": { cat: "area", f: 10000, label: "ha" },
    "ft2": { cat: "area", f: 0.09290304, label: "ft²" },
    "acre": { cat: "area", f: 4046.8564224, label: "acre" },
    "acres": { cat: "area", f: 4046.8564224, label: "acre" }
};

function formatNumber(n) {
    if (!isFinite(n))
        return "";
    if (Math.abs(n) >= 1e9 || (Math.abs(n) > 0 && Math.abs(n) < 1e-4))
        return n.toExponential(4).replace(/\.?0+e/, "e");
    var rounded = Math.round(n * 10000) / 10000;
    return String(rounded);
}

function convertUnits(query) {
    var q = stripAccents((query || "").trim()).replace(/°/g, "");
    var m = q.match(/^(-?\d+(?:[.,]\d+)?)\s*([a-z0-9\/]+)\s+(?:to|in|em|para|->|=)\s+([a-z0-9\/]+)$/);
    if (!m)
        return null;
    var val = parseFloat(m[1].replace(",", "."));
    if (isNaN(val))
        return null;
    var fromU = UNIT_DEFS[m[2]];
    var toU = UNIT_DEFS[m[3]];
    if (!fromU || !toU || fromU.cat !== toU.cat)
        return null;

    var res;
    if (fromU.cat === "temp") {
        var c = val;
        if (fromU.id === "f")
            c = (val - 32) * 5 / 9;
        else if (fromU.id === "k")
            c = val - 273.15;

        if (toU.id === "c")
            res = c;
        else if (toU.id === "f")
            res = c * 9 / 5 + 32;
        else
            res = c + 273.15;
    } else {
        res = (val * fromU.f) / toU.f;
    }

    var formatted = formatNumber(res);
    return {
        expression: m[1] + " " + fromU.label + " → " + toU.label,
        result: formatted + " " + toU.label,
        copyText: formatted
    };
}

// ---------- COLOR CONVERTER ----------

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function rgbToHex(r, g, b) {
    function h(x) {
        var s = clamp(Math.round(x), 0, 255).toString(16).toUpperCase();
        return s.length < 2 ? ("0" + s) : s;
    }
    return "#" + h(r) + h(g) + h(b);
}

function rgbToHsl(r, g, b) {
    var rn = r / 255;
    var gn = g / 255;
    var bn = b / 255;
    var max = Math.max(rn, gn, bn);
    var min = Math.min(rn, gn, bn);
    var h = 0;
    var s = 0;
    var l = (max + min) / 2;
    if (max !== min) {
        var d = max - min;
        s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
        if (max === rn)
            h = (gn - bn) / d + (gn < bn ? 6 : 0);
        else if (max === gn)
            h = (bn - rn) / d + 2;
        else
            h = (rn - gn) / d + 4;
        h /= 6;
    }
    return {
        h: Math.round(h * 360),
        s: Math.round(s * 100),
        l: Math.round(l * 100)
    };
}

function hslToRgb(h, s, l) {
    var hn = ((h % 360) + 360) % 360 / 360;
    var sn = clamp(s, 0, 100) / 100;
    var ln = clamp(l, 0, 100) / 100;
    if (sn === 0) {
        var v = Math.round(ln * 255);
        return { r: v, g: v, b: v };
    }
    function hue2rgb(p, q, t) {
        if (t < 0) t += 1;
        if (t > 1) t -= 1;
        if (t < 1 / 6) return p + (q - p) * 6 * t;
        if (t < 1 / 2) return q;
        if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
        return p;
    }
    var q = ln < 0.5 ? ln * (1 + sn) : ln + sn - ln * sn;
    var p = 2 * ln - q;
    return {
        r: Math.round(hue2rgb(p, q, hn + 1 / 3) * 255),
        g: Math.round(hue2rgb(p, q, hn) * 255),
        b: Math.round(hue2rgb(p, q, hn - 1 / 3) * 255)
    };
}

function parseColorQuery(query) {
    var q = (query || "").trim();
    var r, g, b;

    var mHex6 = q.match(/^#([0-9a-fA-F]{6})$/);
    var mHex3 = q.match(/^#([0-9a-fA-F]{3})$/);
    var mRgb = q.match(/^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})(?:\s*,\s*[\d.]+)?\s*\)$/i);
    var mHsl = q.match(/^hsla?\(\s*(-?\d+(?:\.\d+)?)\s*,\s*(\d+(?:\.\d+)?)%?\s*,\s*(\d+(?:\.\d+)?)%?(?:\s*,\s*[\d.]+)?\s*\)$/i);

    if (mHex6) {
        var hex = mHex6[1];
        r = parseInt(hex.substring(0, 2), 16);
        g = parseInt(hex.substring(2, 4), 16);
        b = parseInt(hex.substring(4, 6), 16);
    } else if (mHex3) {
        var h3 = mHex3[1];
        r = parseInt(h3.charAt(0) + h3.charAt(0), 16);
        g = parseInt(h3.charAt(1) + h3.charAt(1), 16);
        b = parseInt(h3.charAt(2) + h3.charAt(2), 16);
    } else if (mRgb) {
        r = parseInt(mRgb[1], 10);
        g = parseInt(mRgb[2], 10);
        b = parseInt(mRgb[3], 10);
        if (r > 255 || g > 255 || b > 255)
            return null;
    } else if (mHsl) {
        var rgb = hslToRgb(parseFloat(mHsl[1]), parseFloat(mHsl[2]), parseFloat(mHsl[3]));
        r = rgb.r;
        g = rgb.g;
        b = rgb.b;
    } else {
        return null;
    }

    var hexStr = rgbToHex(r, g, b);
    var hsl = rgbToHsl(r, g, b);
    return {
        hex: hexStr,
        rgb: "rgb(" + r + ", " + g + ", " + b + ")",
        hsl: "hsl(" + hsl.h + ", " + hsl.s + "%, " + hsl.l + "%)",
        swatch: hexStr
    };
}

// ---------- DATE & TIMESTAMP CONVERTER ----------

var DAYS_EN = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
var MONTHS_EN = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function pad2(n) {
    return n < 10 ? ("0" + n) : String(n);
}

function formatReadableDate(d) {
    return DAYS_EN[d.getDay()] + ", " + pad2(d.getDate()) + " " + MONTHS_EN[d.getMonth()] + " " + d.getFullYear();
}

function formatReadableDateTime(d) {
    return pad2(d.getDate()) + " " + MONTHS_EN[d.getMonth()] + " " + d.getFullYear() + " " + pad2(d.getHours()) + ":" + pad2(d.getMinutes()) + ":" + pad2(d.getSeconds());
}

function parseDateQuery(query, now) {
    var q = stripAccents((query || "").trim());
    var ref = now || new Date();

    // 1. Current Unix timestamp
    if (q === "timestamp" || q === "unix" || q === "epoch") {
        var secs = Math.floor(ref.getTime() / 1000);
        return {
            expression: "Current Unix Timestamp • " + formatReadableDateTime(ref),
            result: String(secs),
            copyText: String(secs)
        };
    }

    // 2. Unix timestamp -> Date (10 or 13 digits)
    if (/^\d{10}$/.test(q) || /^\d{13}$/.test(q)) {
        var ms = q.length === 10 ? parseInt(q, 10) * 1000 : parseInt(q, 10);
        var dt = new Date(ms);
        if (!isNaN(dt.getTime())) {
            var formatted = formatReadableDateTime(dt);
            return {
                expression: "Unix " + q + " → Local Time",
                result: formatted,
                copyText: dt.toISOString()
            };
        }
    }

    // 3. Relative future/past: "em 10 dias", "in 2 weeks", "ha 5 dias", "10 days ago"
    var mFuture = q.match(/^(?:in|em|daqui\s+a)\s+(\d+)\s+(day|days|dia|dias|week|weeks|semana|semanas|month|months|mes|meses)$/);
    var mPast = q.match(/^(?:ha|faz)\s+(\d+)\s+(day|days|dia|dias|week|weeks|semana|semanas)$/)
        || q.match(/^(\d+)\s+(day|days|dia|dias|week|weeks|semana|semanas)\s+(?:ago|atras)$/);
    if (mFuture || mPast) {
        var isPast = Boolean(mPast);
        var mm = mFuture || mPast;
        var amount = parseInt(mm[1], 10);
        var unit = mm[2];
        var target = new Date(ref.getFullYear(), ref.getMonth(), ref.getDate());
        var sign = isPast ? -1 : 1;
        if (unit.indexOf("week") === 0 || unit.indexOf("semana") === 0)
            target.setDate(target.getDate() + sign * amount * 7);
        else if (unit.indexOf("mes") === 0 || unit.indexOf("month") === 0)
            target.setMonth(target.getMonth() + sign * amount);
        else
            target.setDate(target.getDate() + sign * amount);
        var label = formatReadableDate(target);
        return {
            expression: query.trim(),
            result: label,
            copyText: label
        };
    }

    // 4. Countdown: "dias ate 31/12", "days until 2027-01-01"
    var mUntil = q.match(/^(?:dias\s+ate|days\s+until|until|ate)\s+(\d{1,4})[\/\-](\d{1,2})(?:[\/\-](\d{2,4}))?$/);
    if (mUntil) {
        var p1 = parseInt(mUntil[1], 10);
        var p2 = parseInt(mUntil[2], 10);
        var p3 = mUntil[3] ? parseInt(mUntil[3], 10) : null;
        var tY, tM, tD;
        if (p1 > 31 && p3 !== null) {
            // YYYY-MM-DD
            tY = p1;
            tM = p2 - 1;
            tD = p3;
        } else {
            // DD/MM[/YYYY]
            tD = p1;
            tM = p2 - 1;
            tY = p3 !== null ? (p3 < 100 ? 2000 + p3 : p3) : ref.getFullYear();
        }
        var todayUtc = Date.UTC(ref.getFullYear(), ref.getMonth(), ref.getDate());
        var targetUtc = Date.UTC(tY, tM, tD);
        if (p3 === null && targetUtc < todayUtc) {
            tY += 1;
            targetUtc = Date.UTC(tY, tM, tD);
        }
        var diffDays = Math.round((targetUtc - todayUtc) / 86400000);
        var targetDate = new Date(tY, tM, tD);
        var resText = diffDays === 0 ? "Today!" : (diffDays > 0 ? (diffDays + " days") : (Math.abs(diffDays) + " days ago"));
        return {
            expression: formatReadableDate(targetDate),
            result: resText,
            copyText: resText
        };
    }

    return null;
}

// ---------- WORLD TIME / TIMEZONE QUERY ----------

var WORLD_TIMEZONES = [
    { tz: "UTC", label: "UTC", fallback: 0, k: "utc gmt greenwich universal" },
    { tz: "America/Sao_Paulo", label: "São Paulo", fallback: -180, k: "sao paulo sp brasilia rio brasil brazil brt" },
    { tz: "America/Buenos_Aires", label: "Buenos Aires", fallback: -180, k: "buenos aires argentina" },
    { tz: "America/Santiago", label: "Santiago", fallback: -240, k: "santiago chile" },
    { tz: "America/Bogota", label: "Bogotá", fallback: -300, k: "bogota colombia" },
    { tz: "America/Lima", label: "Lima", fallback: -300, k: "lima peru" },
    { tz: "America/Mexico_City", label: "Mexico City", fallback: -360, k: "mexico city cidade do mexico mexico cdmx" },
    { tz: "America/New_York", label: "New York", fallback: -300, k: "new york nova york nova iorque ny nyc miami boston est edt" },
    { tz: "America/Chicago", label: "Chicago", fallback: -360, k: "chicago dallas houston cst cdt" },
    { tz: "America/Denver", label: "Denver", fallback: -420, k: "denver mst mdt" },
    { tz: "America/Los_Angeles", label: "Los Angeles", fallback: -480, k: "los angeles la san francisco sf seattle california pst pdt" },
    { tz: "America/Toronto", label: "Toronto", fallback: -300, k: "toronto canada montreal ottawa" },
    { tz: "America/Vancouver", label: "Vancouver", fallback: -480, k: "vancouver canada" },
    { tz: "Europe/London", label: "London", fallback: 0, k: "london londres uk inglaterra england reino unido bst" },
    { tz: "Europe/Lisbon", label: "Lisbon", fallback: 0, k: "lisbon lisboa porto portugal" },
    { tz: "Europe/Madrid", label: "Madrid", fallback: 60, k: "madrid barcelona espanha spain" },
    { tz: "Europe/Paris", label: "Paris", fallback: 60, k: "paris franca france cet cest" },
    { tz: "Europe/Berlin", label: "Berlin", fallback: 60, k: "berlin berlim munich alemanha germany" },
    { tz: "Europe/Rome", label: "Rome", fallback: 60, k: "rome roma milao milan italia italy" },
    { tz: "Europe/Amsterdam", label: "Amsterdam", fallback: 60, k: "amsterdam amsterda holanda netherlands" },
    { tz: "Europe/Zurich", label: "Zurich", fallback: 60, k: "zurich zurique suica switzerland" },
    { tz: "Europe/Stockholm", label: "Stockholm", fallback: 60, k: "stockholm estocolmo suecia sweden" },
    { tz: "Europe/Warsaw", label: "Warsaw", fallback: 60, k: "warsaw varsovia polonia poland" },
    { tz: "Europe/Athens", label: "Athens", fallback: 120, k: "athens atenas grecia greece" },
    { tz: "Europe/Istanbul", label: "Istanbul", fallback: 180, k: "istanbul istambul turquia turkey" },
    { tz: "Europe/Moscow", label: "Moscow", fallback: 180, k: "moscow moscou russia" },
    { tz: "Africa/Cairo", label: "Cairo", fallback: 120, k: "cairo egito egypt" },
    { tz: "Africa/Johannesburg", label: "Johannesburg", fallback: 120, k: "johannesburg joanesburgo africa do sul south africa" },
    { tz: "Asia/Dubai", label: "Dubai", fallback: 240, k: "dubai emirados uae abu dhabi" },
    { tz: "Asia/Kolkata", label: "Mumbai", fallback: 330, k: "mumbai delhi india ist bangalore" },
    { tz: "Asia/Bangkok", label: "Bangkok", fallback: 420, k: "bangkok tailandia thailand" },
    { tz: "Asia/Singapore", label: "Singapore", fallback: 480, k: "singapore cingapura singapura" },
    { tz: "Asia/Hong_Kong", label: "Hong Kong", fallback: 480, k: "hong kong hk" },
    { tz: "Asia/Shanghai", label: "Shanghai", fallback: 480, k: "shanghai xangai beijing pequim china" },
    { tz: "Asia/Seoul", label: "Seoul", fallback: 540, k: "seoul seul coreia korea kst" },
    { tz: "Asia/Tokyo", label: "Tokyo", fallback: 540, k: "tokyo toquio japao japan jst osaka" },
    { tz: "Australia/Sydney", label: "Sydney", fallback: 600, k: "sydney melbourne australia" },
    { tz: "Pacific/Auckland", label: "Auckland", fallback: 720, k: "auckland nova zelandia new zealand" }
];

function parseWorldTimeQuery(query, now, tzOffsets, use24h) {
    var q = stripAccents((query || "").trim());
    var m = q.match(/^(?:horas?|horario|time|clock)\s+(?:em\s+|in\s+|na\s+|no\s+|at\s+)?(.+)$/);
    if (!m)
        return null;
    var place = m[1].trim();
    if (place.length < 2)
        return null;

    var match = null;
    for (var i = 0; i < WORLD_TIMEZONES.length; i++) {
        var entry = WORLD_TIMEZONES[i];
        var hay = stripAccents(entry.label + " " + entry.tz + " " + entry.k);
        if (hay.indexOf(place) !== -1) {
            match = entry;
            break;
        }
    }
    if (!match)
        return null;

    var ref = now || new Date();
    var localOffsetMin = -ref.getTimezoneOffset();
    var hasExact = Boolean(tzOffsets && tzOffsets[match.tz] !== undefined);
    var targetOffsetMin = hasExact ? tzOffsets[match.tz] : match.fallback;
    var diffMin = targetOffsetMin - localOffsetMin;
    var targetDate = new Date(ref.getTime() + diffMin * 60000);

    var hrs = targetDate.getHours();
    var mins = targetDate.getMinutes();
    var timeStr;
    if (use24h) {
        timeStr = pad2(hrs) + ":" + pad2(mins);
    } else {
        var ampm = hrs >= 12 ? "PM" : "AM";
        var h12 = hrs % 12;
        if (h12 === 0)
            h12 = 12;
        timeStr = pad2(h12) + ":" + pad2(mins) + " " + ampm;
    }

    var offsetStr = "Local";
    if (diffMin !== 0) {
        var sign = diffMin > 0 ? "+" : "-";
        var absM = Math.abs(diffMin);
        var oH = Math.floor(absM / 60);
        var oM = absM % 60;
        offsetStr = oM > 0 ? (sign + oH + ":" + pad2(oM)) : (sign + oH + "h");
    }

    var localDayVal = Date.UTC(ref.getFullYear(), ref.getMonth(), ref.getDate());
    var targetDayVal = Date.UTC(targetDate.getFullYear(), targetDate.getMonth(), targetDate.getDate());
    var dayDiff = Math.round((targetDayVal - localDayVal) / 86400000);
    var dayNote = dayDiff > 0 ? "Tomorrow" : (dayDiff < 0 ? "Yesterday" : "Today");

    return {
        tz: match.tz,
        hasExactOffset: hasExact,
        expression: match.label + " (" + offsetStr + ") • " + dayNote + ", " + pad2(targetDate.getDate()) + " " + MONTHS_EN[targetDate.getMonth()],
        result: timeStr,
        copyText: match.label + ": " + timeStr
    };
}
