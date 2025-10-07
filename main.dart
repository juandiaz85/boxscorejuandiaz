
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(SoftScoreProVisualApp());
}

class SoftScoreProVisualApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final primary = Color(0xFF0B3D91); // navy blue
    final accent = Colors.white;
    return MaterialApp(
      title: 'SoftScore Pro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(
          primary: primary,
          secondary: accent,
        ),
        scaffoldBackgroundColor: Color(0xFFF6F9FF),
        appBarTheme: AppBarTheme(backgroundColor: primary, foregroundColor: Colors.white),
        cardColor: Colors.white,
        textTheme: TextTheme(bodyText2: TextStyle(color: Colors.black87)),
      ),
      darkTheme: ThemeData.dark(),
      home: HomePage(),
    );
  }
}

// Simple models (compact)
class Player {
  String id;
  String name;
  int ab = 0, h = 0, bb = 0, rbi = 0, so = 0, doubles = 0, triples = 0, hr = 0;
  Player({required this.id, required this.name});
  double get avg => ab == 0 ? 0.0 : h / ab;
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'ab':ab,'h':h,'bb':bb,'rbi':rbi,'so':so,'2b':doubles,'3b':triples,'hr':hr};
  factory Player.fromJson(Map<String,dynamic> j)=>Player(id:j['id'], name:j['name'])..ab=j['ab']??0..h=j['h']??0..bb=j['bb']??0..rbi=j['rbi']??0..so=j['so']??0..doubles=j['2b']??0..triples=j['3b']??0..hr=j['hr']??0;
}

class Team {
  String id; String name; List<Player> roster;
  Team({required this.id, required this.name, List<Player>? roster}):roster=roster??[];
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'roster':roster.map((p)=>p.toJson()).toList()};
  factory Team.fromJson(Map<String,dynamic> j)=>Team(id:j['id'], name:j['name'], roster:(j['roster'] as List? ?? []).map((e)=>Player.fromJson(e)).toList());
}

class Game {
  String id; String name; Team home; Team away; int innings; List<int> homeRuns; List<int> awayRuns; DateTime createdAt;
  int currentInning = 1; bool top = true; int outsInHalf = 0; int awayIdx=0, homeIdx=0;
  Game({required this.id, required this.name, required this.home, required this.away, this.innings=7})
  : homeRuns=List.filled(7,0), awayRuns=List.filled(7,0), createdAt=DateTime.now();
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'home':home.toJson(),'away':away.toJson(),'innings':innings,'homeRuns':homeRuns,'awayRuns':awayRuns,'createdAt':createdAt.toIso8601String(),'currentInning':currentInning,'top':top,'outsInHalf':outsInHalf,'awayIdx':awayIdx,'homeIdx':homeIdx};
  factory Game.fromJson(Map<String,dynamic> j){
    final g = Game(id:j['id'], name:j['name'], home:Team.fromJson(j['home']), away:Team.fromJson(j['away']), innings:j['innings']??7);
    g.homeRuns = (j['homeRuns'] as List? ?? []).map((e)=>e as int).toList();
    g.awayRuns = (j['awayRuns'] as List? ?? []).map((e)=>e as int).toList();
    g.createdAt = j['createdAt']!=null?DateTime.parse(j['createdAt']):DateTime.now();
    g.currentInning = j['currentInning'] ?? 1;
    g.top = j['top'] ?? true;
    g.outsInHalf = j['outsInHalf'] ?? 0;
    g.awayIdx = j['awayIdx'] ?? 0;
    g.homeIdx = j['homeIdx'] ?? 0;
    return g;
  }
}

class Storage {
  static const key = 'softscore_visual_games_v1';
  static Future<List<Game>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if(raw==null) return [];
    final arr = jsonDecode(raw) as List;
    return arr.map((e)=>Game.fromJson(e)).toList();
  }
  static Future<void> save(List<Game> games) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(games.map((g)=>g.toJson()).toList()));
  }
}

// Home page - dashboard style
class HomePage extends StatefulWidget { @override _HomePageState createState()=>_HomePageState(); }
class _HomePageState extends State<HomePage> {
  List<Game> games = []; bool loading=true; final uuid=Uuid();
  @override void initState(){ super.initState(); _load(); }
  Future<void> _load() async { games = await Storage.load(); setState(()=>loading=false); }
  Future<void> _save() async => await Storage.save(games);
  void _newGame() async {
    final names = await showDialog<Map<String,String>>(context:context, builder:(_){
      final away=TextEditingController(); final home=TextEditingController();
      return AlertDialog(title:Text('Nuevo juego'), content: Column(mainAxisSize:MainAxisSize.min, children:[TextField(controller:away, decoration:InputDecoration(labelText:'Equipo visitante')), TextField(controller:home, decoration:InputDecoration(labelText:'Equipo local'))]), actions:[TextButton(onPressed:()=>Navigator.pop(context), child:Text('Cancelar')), TextButton(onPressed:()=>Navigator.pop(context, {'away':away.text,'home':home.text}), child:Text('Crear'))]);});
    if(names==null) return;
    if((names['away']??'').isEmpty || (names['home']??'').isEmpty) return;
    final away = Team(id:uuid.v4(), name:names['away']!);
    final home = Team(id:uuid.v4(), name:names['home']!);
    final g = Game(id:uuid.v4(), name:'${names['away']} vs ${names['home']}', home:home, away:away);
    games.add(g);
    await _save();
    setState(()=>{});
    Navigator.push(context, MaterialPageRoute(builder:(_)=>GamePage(game:g))).then((v){ _load(); });
  }
  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(title:Text('SoftScore Pro'), actions:[IconButton(icon:Icon(Icons.add), onPressed:_newGame)]),
      body: loading? Center(child:CircularProgressIndicator()) : Padding(padding:EdgeInsets.all(12), child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
        Text('Partidos recientes', style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        SizedBox(height:8),
        Expanded(child: games.isEmpty? Center(child:Text('Sin partidos. Pulsa + para crear uno.')) : ListView.builder(itemCount:games.length, itemBuilder:(c,i){
          final g=games[i];
          final homeTotal=g.homeRuns.fold(0,(a,b)=>a+b); final awayTotal=g.awayRuns.fold(0,(a,b)=>a+b);
          return Card(child:ListTile(leading: CircleAvatar(backgroundColor: Color(0xFF0B3D91), child: Text(g.currentInning.toString(), style:TextStyle(color:Colors.white))), title:Text(g.name), subtitle:Text('${g.away.name} ${awayTotal} - ${homeTotal} ${g.home.name}'), onTap:(){ Navigator.push(context, MaterialPageRoute(builder:(_)=>GamePage(game:g))).then((v)=>_load()); }, trailing: PopupMenuButton<String>(onSelected:(v)async{ if(v=='delete'){ games.removeAt(i); await _save(); setState((){}); }}, itemBuilder:(_)=>[PopupMenuItem(child:Text('Eliminar'), value:'delete')]),), );
        }))
      ]))
    );
  }
}

// Game page with visual controls
class GamePage extends StatefulWidget { final Game game; GamePage({required this.game}); @override _GamePageState createState()=>_GamePageState(); }
class _GamePageState extends State<GamePage> {
  late Game g; final uuid=Uuid();
  @override void initState(){ super.initState(); g=widget.game; }
  Future<void> _persist(){ return Storage.save([g]); } // simple save for demo
  void _addPlayer(Team t) async {
    final name = await showDialog<String>(context:context, builder:(_){ final ctrl=TextEditingController(); return AlertDialog(title:Text('Agregar jugador'), content:TextField(controller:ctrl, decoration:InputDecoration(labelText:'Nombre')), actions:[TextButton(onPressed:()=>Navigator.pop(context), child:Text('Cancelar')), TextButton(onPressed:()=>Navigator.pop(context, ctrl.text), child:Text('Agregar'))]);});
    if(name==null || name.isEmpty) return;
    t.roster.add(Player(id:uuid.v4(), name:name));
    setState(()=>{});
    await _saveAll();
  }
  Future<void> _saveAll() async {
    final list = await Storage.load();
    final idx = list.indexWhere((x)=>x.id==g.id);
    if(idx>=0) list[idx]=g; else list.add(g);
    await Storage.save(list);
  }
  void _recordAtBat(Team batting) async {
    if(batting.roster.isEmpty){ ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Agrega jugadores primero'))); return; }
    final idx = batting==g.away? g.awayIdx % batting.roster.length : g.homeIdx % batting.roster.length;
    final p = batting.roster[idx];
    final choice = await showDialog<String>(context:context, builder:(_)=>SimpleDialog(title:Text('Turno - ${p.name}'), children:[SimpleDialogOption(child:Text('Hit (single)'), onPressed: ()=>Navigator.pop(context,'single')), SimpleDialogOption(child:Text('HR'), onPressed: ()=>Navigator.pop(context,'hr')), SimpleDialogOption(child:Text('Out'), onPressed: ()=>Navigator.pop(context,'out')), SimpleDialogOption(child:Text('Walk'), onPressed: ()=>Navigator.pop(context,'walk'))])); 
    if(choice==null) return;
    setState(() {
      if(choice=='single'){ p.h+=1; p.ab+=1; _addRuns(1); }
      else if(choice=='hr'){ p.h+=1; p.hr+=1; p.ab+=1; p.rbi+=1; _addRuns(1); }
      else if(choice=='out'){ p.ab+=1; g.outsInHalf+=1; }
      else if(choice=='walk'){ p.bb+=1; }
      if(batting==g.away) g.awayIdx++; else g.homeIdx++;
      if(g.outsInHalf>=3){ g.outsInHalf=0; if(g.top) g.top=false; else { g.top=true; g.currentInning+=1; g.homeRuns.add(0); g.awayRuns.add(0); } }
    });
    await _saveAll();
  }
  void _addRuns(int n){ final idx = g.currentInning-1; if(g.top) g.awayRuns[idx] = (g.awayRuns.length>idx? g.awayRuns[idx]:0) + n; else g.homeRuns[idx] = (g.homeRuns.length>idx? g.homeRuns[idx]:0) + n; }
  @override Widget build(BuildContext context){
    final homeTotal=g.homeRuns.fold(0,(a,b)=>a+b); final awayTotal=g.awayRuns.fold(0,(a,b)=>a+b);
    return Scaffold(appBar:AppBar(title:Text(g.name)), body:Padding(padding:EdgeInsets.all(12), child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
      // Scoreboard card
      Card(elevation:4, child:Padding(padding:EdgeInsets.all(12), child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween, children:[
        Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Text('Inning ${g.currentInning} - ${g.top?'Top':'Bot'}', style:TextStyle(fontWeight:FontWeight.bold)), SizedBox(height:6), Text('Outs: ${g.outsInHalf}')]),
        Column(children:[Text('${g.away.name}', style:TextStyle(fontWeight:FontWeight.bold)), Text('$awayTotal', style:TextStyle(fontSize:20))]),
        Column(children:[Text('${g.home.name}', style:TextStyle(fontWeight:FontWeight.bold)), Text('$homeTotal', style:TextStyle(fontSize:20))]),
      ]))),
      SizedBox(height:8),
      // Controls
      Row(children:[ ElevatedButton.icon(onPressed:()=>_recordAtBat(g.top? g.away : g.home), icon:Icon(Icons.sports_baseball), label:Text('Registrar turno')), SizedBox(width:8), ElevatedButton.icon(onPressed:()=>setState(()=>g.outsInHalf=(g.outsInHalf+1)%4), icon:Icon(Icons.cancel), label:Text('+ Out')), SizedBox(width:8), ElevatedButton.icon(onPressed:()=>setState(()=>_addRuns(1)), icon:Icon(Icons.add_circle), label:Text('+1 Carrera')) ]),
      SizedBox(height:12),
      // Rosters
      Expanded(child:Row(children:[ Expanded(child:teamCard(g.away)), SizedBox(width:8), Expanded(child:teamCard(g.home)) ]))
    ])));
  }

  Widget teamCard(Team t){ return Card(child:Padding(padding:EdgeInsets.all(8), child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[ Row(mainAxisAlignment:MainAxisAlignment.spaceBetween, children:[ Text(t.name, style:TextStyle(fontWeight:FontWeight.bold)), IconButton(onPressed:()=>_addPlayer(t), icon:Icon(Icons.person_add)) ]), Divider(), t.roster.isEmpty? Center(child:Text('No hay jugadores')): Expanded(child:ListView.builder(itemCount:t.roster.length,itemBuilder:(c,i){ final p=t.roster[i]; return ListTile(title:Text(p.name), subtitle:Text('AB:${p.ab} H:${p.h} AVG:${p.avg.toStringAsFixed(3)}')); })) ]))); }
}
