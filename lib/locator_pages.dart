import 'dart:async';
import 'dart:math' as math;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'station_data.dart';
import 'theme.dart';
import 'widgets.dart';

export 'station_data.dart' show Station;

/// Public OSM tiles are requested only while the locator is visible and online.
const osmTileUrl='https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const osmAttribution='© OpenStreetMap contributors';
const osmCopyrightUrl='https://www.openstreetmap.org/copyright';

class LocatorPage extends StatefulWidget {
  final ValueChanged<Station> showStation;
  final bool active;
  final bool onlineMapsEnabled;
  final Future<List<Station>> Function()? stationLoader;
  const LocatorPage({super.key,required this.showStation,this.active=true,this.onlineMapsEnabled=true,this.stationLoader});
  @override State<LocatorPage> createState()=>_LocatorPageState();
}

class _LocatorPageState extends State<LocatorPage> with WidgetsBindingObserver {
  final search=TextEditingController();
  late Future<List<Station>> data;
  StreamSubscription<List<ConnectivityResult>>? connection;
  String area='All';
  bool networkAvailable=false,preferOffline=false,locating=false;
  Position? position;
  StreamSubscription<Position>? locationUpdates;
  StreamSubscription<ServiceStatus>? locationServices;
  Timer? firstFixTimer;
  bool tracking=false;
  int locationRequest=0;
  String? locationMessage;
  bool tileFailure=false;
  int mapRetry=0;
  bool get mapConfigured=>widget.onlineMapsEnabled;

  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    data=(widget.stationLoader??loadStations)();
    if(mapConfigured){
      connection=Connectivity().onConnectivityChanged.listen(
        updateConnection,onError:(Object error){
          if(mounted)setState(()=>networkAvailable=false);
        },
      );
      checkConnection();
    }
  }

  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed&&mapConfigured)checkConnection();
    // Do not track in the background. Inactive can be a permission dialog.
    if(state==AppLifecycleState.paused||state==AppLifecycleState.detached||
        state==AppLifecycleState.hidden){
      if(tracking)stopLocation();
    }
  }
  @override void didUpdateWidget(covariant LocatorPage oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.active&&!widget.active&&tracking){
      stopLocation(rebuild:false);
    }
  }
  void updateConnection(List<ConnectivityResult> results){
    if(!mounted)return;
    final available=results.any((v)=>v!=ConnectivityResult.none);
    if(available==networkAvailable)return;
    setState((){networkAvailable=available;tileFailure=false;mapRetry++;});
  }
  Future<void> checkConnection() async {
    try{updateConnection(await Connectivity().checkConnectivity());}
    catch(_){if(mounted)setState(()=>networkAvailable=false);}
  }

  @override void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    connection?.cancel();
    cancelLocation();
    search.dispose();
    super.dispose();
  }

  void setArea(String value){
    setState((){area=value;tileFailure=false;});
  }

  void reportTileFailure(){
    // A network tile can fail even when Wi-Fi/mobile data is connected.
    // Defer state changes to avoid updating during a tile's build.
    scheduleMicrotask((){
      if(mounted&&widget.active&&!preferOffline&&networkAvailable&&!tileFailure){
        setState(()=>tileFailure=true);
      }
    });
  }

  void toggleMap(){
    setState((){preferOffline=!preferOffline;tileFailure=false;mapRetry++;});
  }

  // The request counter prevents late permission/GPS results from
  // re-enabling tracking after the user turns it off or leaves the tab.
  bool currentRequest(int id)=>mounted&&widget.active&&tracking&&id==locationRequest;

  void cancelLocation(){
    locationRequest++;
    firstFixTimer?.cancel();
    firstFixTimer=null;
    locationUpdates?.cancel();
    locationUpdates=null;
    locationServices?.cancel();
    locationServices=null;
  }

  void stopLocation({String? message,bool rebuild=true}){
    cancelLocation();
    void reset(){
      tracking=false;
      locating=false;
      position=null;
      locationMessage=message;
      mapRetry++; // Return the camera to the campus overview.
    }
    if(rebuild&&mounted){setState(reset);}else{reset();}
  }

  Future<void> locate() async {
    if(tracking||!widget.active)return;
    final id=++locationRequest;
    setState((){tracking=true;locating=true;locationMessage=null;position=null;});
    try{
      final enabled=await Geolocator.isLocationServiceEnabled();
      if(!currentRequest(id))return;
      if(!enabled){
        stopLocation(message:'Turn on device location services, then try again.');
        return;
      }
      var permission=await Geolocator.checkPermission();
      if(!currentRequest(id))return;
      if(permission==LocationPermission.denied||permission==LocationPermission.unableToDetermine){
        permission=await Geolocator.requestPermission();
      }
      if(!currentRequest(id))return;
      if(permission!=LocationPermission.whileInUse&&permission!=LocationPermission.always){
        stopLocation(message:permission==LocationPermission.deniedForever
          ?'Location permission is blocked. Allow it in your app settings, then try again.'
          :'Location permission was not granted. You can still browse stations.');
        return;
      }
      firstFixTimer=Timer(const Duration(seconds:25),(){
        if(currentRequest(id)&&position==null)setState((){
          locating=false;
          locationMessage='Waiting for GPS. Try moving near a window or outdoors. You can stop tracking at any time.';
        });
      });
      locationUpdates=Geolocator.getPositionStream(locationSettings:const LocationSettings(
        accuracy:LocationAccuracy.high,distanceFilter:10,
      )).listen((result){
        if(!currentRequest(id))return;
        firstFixTimer?.cancel();
        setState((){
          position=result;
          locating=false;
          locationMessage='Live location is on. Distances are approximate, straight-line distances to buildings.';
        });
      },onError:(Object error){
        if(currentRequest(id))stopLocation(message:'Could not obtain your location. Check location services and permissions, then try again.');
      },onDone:(){
        if(currentRequest(id))stopLocation(message:'Location updates stopped. Tap Use my location to reconnect.');
      });
      // Browsers may not implement the location-service status stream.
      if(!kIsWeb&&(defaultTargetPlatform==TargetPlatform.android||
          defaultTargetPlatform==TargetPlatform.iOS)){
        locationServices=Geolocator.getServiceStatusStream().listen((status){
          if(currentRequest(id)&&status==ServiceStatus.disabled){
            stopLocation(message:'Device location was turned off. Turn it on to resume tracking.');
          }
        },onError:(Object error){});
      }
    }catch(_){
      if(currentRequest(id))stopLocation(message:'Could not start location. Check permissions and location services, then try again.');
    }
  }

  double? distance(Station station){
    final p=position;
    return p==null?null:station.distanceFrom(p.latitude,p.longitude);
  }

  String stationSubtitle(Station station){
    final d=distance(station);
    final status=station.statusLabel;
    return d==null?'${station.area} • $status':
      '${station.area} • ≈ ${formatStationDistance(d)} · $status';
  }

  Future<void> mapInfo() async {
    await showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(
      child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(22,0,22,24),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text('Map information',style:Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height:10),
          const Text('Station reports are provided by students. Most building coordinates come from the official UPM directories. The café and MSN block positions are estimated from map locations identified by a project member. Exact dispenser positions, access and hours are not verified.'),
          const SizedBox(height:10),
          const Text('Online map imagery is provided by OpenStreetMap. The offline overview uses bundled building coordinates and remains available without downloaded map tiles. External walking directions open Google Maps separately.'),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse('https://kc.upm.edu.my/lokasi')),child:const Text('UPM college location directory')),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse('https://fsktm.upm.edu.my/lokasi')),child:const Text('UPM faculty location directory')),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse(osmCopyrightUrl)),child:const Text('OpenStreetMap attribution and licence')),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse('https://operations.osmfoundation.org/policies/tiles/')),child:const Text('OpenStreetMap tile usage policy')),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse('https://osmfoundation.org/wiki/Privacy_Policy')),child:const Text('OpenStreetMap privacy policy')),
          TextButton(onPressed:()=>openExternal(ctx,Uri.parse('https://www.openstreetmap.org/fixthemap')),child:const Text('Report a map issue')),
        ],
      )),
    ));
  }

  @override Widget build(BuildContext context)=>FutureBuilder<List<Station>>(
    future:data,builder:(context,snapshot){
      final all=snapshot.data??const <Station>[];
      final visible=filterStations(all,search.text,area);
      final pins=visible.where((s)=>s.reported&&s.hasCoordinates).toList();
      if(position!=null){
        visible.sort((a,b){
          final da=distance(a),db=distance(b);
          if(da==null&&db==null)return a.title.compareTo(b.title);
          if(da==null)return 1;
          if(db==null)return -1;
          return da.compareTo(db);
        });
      }
      final liveMap=mapConfigured&&networkAvailable&&!preferOffline&&widget.active;
      return PageBody(children:[
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Expanded(child:Heading('Water stations',subtitle:'UPM Serdang campus')),
          IconButton(tooltip:'Map information',onPressed:mapInfo,icon:const Icon(Icons.info_outline_rounded,color:SiplyColors.primaryDark)),
        ]),
        TextField(controller:search,onChanged:(_)=>setState((){}),
          decoration:InputDecoration(prefixIcon:const Icon(Icons.search_rounded),hintText:'Search buildings',
            suffixIcon:search.text.isEmpty?null:IconButton(tooltip:'Clear search',onPressed:(){
              search.clear();setState(()=>area='All');
            },icon:const Icon(Icons.close_rounded)))),
        Wrap(spacing:7,runSpacing:4,children:[
          for(final item in [('All','All stations'),('Kolej Canselor','Kolej Canselor'),('FSKTM','FSKTM')])
            ChoiceChip(label:Text(item.$2),selected:area==item.$1,onSelected:(_)=>setArea(item.$1)),
        ]),
        if(snapshot.connectionState==ConnectionState.waiting)
          const Surface(child:Center(child:Padding(padding:EdgeInsets.all(25),child:CircularProgressIndicator())))
        else if(snapshot.hasError)
          Surface(child:Column(children:[
            const Text('Could not load the local station directory.'),
            TextButton(onPressed:()=>setState(()=>data=(widget.stationLoader??loadStations)()),child:const Text('Try again')),
          ]))
        else ...[
          Surface(padding:const EdgeInsets.fromLTRB(8,8,8,11),radius:24,child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Padding(padding:const EdgeInsets.fromLTRB(8,3,8,9),child:Row(children:[
                Icon(liveMap?Icons.map_outlined:Icons.map_rounded,size:19,color:SiplyColors.primary),
                const SizedBox(width:7),
                Expanded(child:Text(liveMap?'OpenStreetMap':'Offline campus overview',
                  style:const TextStyle(fontWeight:FontWeight.w700))),
                if(mapConfigured&&networkAvailable&&widget.active)
                  TextButton(onPressed:toggleMap,
                    child:Text(liveMap?'Offline map':'Online map')),
              ])),
              ClipRRect(borderRadius:BorderRadius.circular(15),child:SizedBox(height:280,
                child:liveMap?CampusOsmMap(
                  key:ValueKey('upm-osm-$mapRetry'),stations:pins,area:area,
                  position:position,onSelect:widget.showStation,onTileError:reportTileFailure,
                ):OfflineCampusMap(stations:pins,onSelect:widget.showStation,onArea:setArea))),
              const SizedBox(height:9),
              Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Text(
                liveMap?'Pins identify buildings, not exact dispensers.':
                'Local building positions • schematic, not a walking-route map.',
                style:Theme.of(context).textTheme.bodySmall)),
              if(!mapConfigured)const Padding(
                padding:EdgeInsets.fromLTRB(8,5,8,0),child:Text('Online map disabled. The local directory remains available.',style:TextStyle(fontSize:12,color:SiplyColors.muted))),
              if(mapConfigured&&!networkAvailable)const Padding(
                padding:EdgeInsets.fromLTRB(8,5,8,0),child:Text('Network unavailable. Station list and local map remain usable.',style:TextStyle(fontSize:12,color:SiplyColors.muted))),
              if(liveMap&&tileFailure)Padding(
                padding:const EdgeInsets.fromLTRB(8,5,8,0),child:Column(
                  crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Some map tiles failed to load. You can use the offline map or retry.',style:TextStyle(fontSize:12,color:SiplyColors.muted)),
                    TextButton(onPressed:()=>setState((){tileFailure=false;mapRetry++;}),child:const Text('Retry online map')),
                  ],
                )),
            ],
          )),
          OutlinedButton.icon(
            onPressed:tracking?()=>stopLocation():locate,
            icon:Icon(tracking?Icons.location_off_outlined:Icons.my_location_rounded),
            label:Text(tracking?'Stop live location':'Use my location')),
          if(tracking)Surface(child:Row(children:[
            if(locating)const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))
            else Icon(Icons.circle,size:12,color:position==null?SiplyColors.muted:const Color(0xFF2677CF)),
            const SizedBox(width:10),
            Expanded(child:Text(position==null?'Waiting for location…':'Live location on',
              style:const TextStyle(fontWeight:FontWeight.w600))),
          ])),
          if(locationMessage!=null)Text(locationMessage!,style:Theme.of(context).textTheme.bodySmall),
          if(position!=null&&!liveMap)const Text(
            'GPS distances are available offline. Switch to the online map to see your live location pin.',
            style:TextStyle(color:SiplyColors.muted,fontSize:12)),
          Row(children:[
            Expanded(child:Text(position==null?'Campus stations':'Nearby stations',style:Theme.of(context).textTheme.titleLarge)),
            Text('${visible.length}',style:Theme.of(context).textTheme.bodySmall),
          ]),
          if(visible.isEmpty)const EmptyState(icon:Icons.search_off_rounded,title:'No matching stations',subtitle:'Try another building or choose All stations.')
          else for(final station in visible)ActionRow(
            icon:station.reported?Icons.location_on_outlined:Icons.info_outline_rounded,
            title:station.title,
            subtitle:stationSubtitle(station),
            onTap:()=>widget.showStation(station),
          ),
        ],
      ]);
    },
  );
}

class CampusOsmMap extends StatefulWidget{
  final List<Station> stations;
  final String area;
  final Position? position;
  final ValueChanged<Station> onSelect;
  final VoidCallback onTileError;
  const CampusOsmMap({super.key,required this.stations,required this.area,
    this.position,required this.onSelect,required this.onTileError});
  @override State<CampusOsmMap> createState()=>_CampusOsmMapState();
}

class _CampusOsmMapState extends State<CampusOsmMap>{
  final mapController=MapController();
  bool ready=false,followUser=true;
  LatLng? get userPoint{
    final p=widget.position;
    return p==null?null:LatLng(p.latitude,p.longitude);
  }
  void recenter({bool first=false}){
    final point=userPoint;
    if(!ready||point==null)return;
    mapController.move(point,first?16.5:mapController.camera.zoom);
  }
  LatLng get campusCenter=>switch(widget.area){
    'Kolej Canselor'=>const LatLng(2.9951,101.7100),
    'FSKTM'=>const LatLng(2.999613,101.7103529),
    _=>const LatLng(2.9971,101.7100),
  };
  double get campusZoom=>widget.area=='All'?15.8:17.1;
  void showCampus(){
    followUser=false;
    if(ready)mapController.move(campusCenter,campusZoom);
  }
  @override void didUpdateWidget(covariant CampusOsmMap oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.area!=oldWidget.area){
      followUser=false;
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted)showCampus();
      });
    }else if(widget.position!=null&&widget.position!=oldWidget.position&&followUser){
      final first=oldWidget.position==null;
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&followUser)recenter(first:first);
      });
    }
  }
  @override void dispose(){
    ready=false;
    mapController.dispose();
    super.dispose();
  }
  @override Widget build(BuildContext context){
    return Stack(children:[
      Positioned.fill(child:FlutterMap(
        mapController:mapController,
        options:MapOptions(
          initialCenter:userPoint??campusCenter,
          initialZoom:userPoint!=null?16.5:campusZoom,
          minZoom:3,maxZoom:19,
          onMapReady:(){
            ready=true;
            WidgetsBinding.instance.addPostFrameCallback((_){
              if(mounted&&followUser&&userPoint!=null)recenter(first:true);
            });
          },
          onPositionChanged:(_,hasGesture){
            if(hasGesture)followUser=false;
          },
          interactionOptions:const InteractionOptions(
            flags:InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children:[
          TileLayer(
            urlTemplate:osmTileUrl,
            userAgentPackageName:'com.siply.siply',
            maxNativeZoom:19,
            panBuffer:0,
            errorTileCallback:(_,__,___)=>widget.onTileError(),
          ),
          MarkerLayer(markers:[
            for(final s in widget.stations)Marker(
              point:LatLng(s.latitude!,s.longitude!),
              width:42,height:42,
              child:Semantics(
                button:true,label:s.title,
                child:Tooltip(
                  message:'${s.title} · ${s.statusLabel}',
                  child:Material(
                    color:SiplyColors.primary,
                    elevation:3,shape:const CircleBorder(side:BorderSide(color:Colors.white,width:2)),
                    child:InkWell(
                      key:ValueKey('osm-pin-${s.id}'),
                      customBorder:const CircleBorder(),onTap:()=>widget.onSelect(s),
                      child:const Center(child:Icon(Icons.water_drop_rounded,color:Colors.white,size:22)),
                    ),
                  ),
                ),
              ),
            ),
            if(userPoint!=null)Marker(
              point:userPoint!,width:38,height:38,
              child:Semantics(label:'Your live location',
                child:Tooltip(message:'Your live location',child:Container(
                  decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0x332677CF),
                    border:Border.all(color:const Color(0x662677CF))),
                  alignment:Alignment.center,
                  child:Container(width:18,height:18,decoration:BoxDecoration(
                    shape:BoxShape.circle,color:const Color(0xFF2677CF),
                    border:Border.all(color:Colors.white,width:3),
                    boxShadow:const [BoxShadow(color:Color(0x33000000),blurRadius:3)],
                  )),
                )),
              ),
            ),
          ]),
        ],
      )),
      if(userPoint!=null)Positioned(top:8,right:8,child:Material(
        color:Colors.white,elevation:2,borderRadius:BorderRadius.circular(12),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          IconButton(tooltip:'Centre on my location',
            icon:const Icon(Icons.my_location_rounded,color:Color(0xFF2677CF)),
            onPressed:(){followUser=true;recenter(first:true);}),
          IconButton(tooltip:'Return to campus',
            icon:const Icon(Icons.school_outlined,color:SiplyColors.primaryDark),
            onPressed:showCampus),
        ]),
      )),
      // The map attribution must remain visible, including on a small screen.
      Positioned(right:0,bottom:0,child:Material(
        color:const Color(0xF0FFFFFF),
        borderRadius:const BorderRadius.only(topLeft:Radius.circular(6)),
        child:InkWell(
          onTap:()=>openExternal(context,Uri.parse(osmCopyrightUrl)),
          child:const Padding(padding:EdgeInsets.symmetric(horizontal:7,vertical:4),
            child:Text(osmAttribution,style:TextStyle(color:Color(0xFF333344),fontSize:10,fontWeight:FontWeight.w600,decoration:TextDecoration.underline))),
        ),
      )),
    ]);
  }
}

/// Offline schematic built from UPM building coordinates and the reported café and MSN block locations.
/// No streets or map imagery are included; points are approximate building locations.
class OfflineCampusMap extends StatelessWidget {
  final List<Station> stations;
  final ValueChanged<Station> onSelect;
  final ValueChanged<String> onArea;
  const OfflineCampusMap({super.key,required this.stations,required this.onSelect,required this.onArea});

  @override Widget build(BuildContext context){
    if(stations.isEmpty)return const ColoredBox(color:SiplyColors.blueLight,child:Center(
      child:Padding(padding:EdgeInsets.all(20),child:Text('No mapped building for this selection. Check the station list below.',textAlign:TextAlign.center))));
    final groups=stations.map((s)=>s.area).toSet();
    final grouped=groups.length>1;
    // On the campus overview, cluster the dense college blocks to prevent
    // overlapping markers; tapping the cluster opens its individual block pins.
    final points=grouped
      ?[for(final g in groups) (
          id:g,label:g,
          lat:stations.where((s)=>s.area==g).map((s)=>s.latitude!).reduce((a,b)=>a+b)/stations.where((s)=>s.area==g).length,
          lon:stations.where((s)=>s.area==g).map((s)=>s.longitude!).reduce((a,b)=>a+b)/stations.where((s)=>s.area==g).length,
          action:()=>onArea(g),
        )]
      :[for(final s in stations)(id:s.id,label:s.title,lat:s.latitude!,lon:s.longitude!,action:()=>onSelect(s))];

    return LayoutBuilder(builder:(context,box){
      final w=box.maxWidth,h=box.maxHeight;
      final minLat=points.map((p)=>p.lat).reduce(math.min),maxLat=points.map((p)=>p.lat).reduce(math.max);
      final minLon=points.map((p)=>p.lon).reduce(math.min),maxLon=points.map((p)=>p.lon).reduce(math.max);
      final scale=math.min((w-70).clamp(1.0,double.infinity)/math.max(maxLon-minLon,.0002),
        (h-86).clamp(1.0,double.infinity)/math.max(maxLat-minLat,.0002));
      Offset offset(double lat,double lon)=>Offset(
        w/2+(lon-(minLon+maxLon)/2)*scale,
        h/2-(lat-(minLat+maxLat)/2)*scale,
      );
      return DecoratedBox(
        decoration:const BoxDecoration(gradient:LinearGradient(colors:[SiplyColors.lavenderLight,SiplyColors.blueLight],begin:Alignment.topLeft,end:Alignment.bottomRight)),
        child:Stack(children:[
          const Positioned.fill(child:CustomPaint(painter:_CoordinateGrid())),
          const Positioned(top:10,right:12,child:Column(children:[
            Text('N',style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:SiplyColors.muted)),
            Icon(Icons.navigation_rounded,size:17,color:SiplyColors.primary),
          ])),
          for(final p in points)Positioned(
            left:(offset(p.lat,p.lon).dx-26).clamp(0.0,math.max(0.0,w-52)).toDouble(),
            top:(offset(p.lat,p.lon).dy-26).clamp(0.0,math.max(0.0,h-52)).toDouble(),
            child:Tooltip(message:p.label,child:IconButton(
              key:ValueKey('offline-pin-${p.id}'),
              onPressed:p.action,icon:Icon(grouped?Icons.apartment_rounded:Icons.water_drop_rounded,color:Colors.white,size:20),
              style:IconButton.styleFrom(backgroundColor:SiplyColors.primaryDark,
                padding:const EdgeInsets.all(9),minimumSize:const Size(42,42)),
            )),
          ),
          if(grouped)for(final p in points)Positioned(
            left:(offset(p.lat,p.lon).dx-70).clamp(0.0,math.max(0.0,w-140)).toDouble(),
            top:(offset(p.lat,p.lon).dy+21).clamp(0.0,math.max(0.0,h-28)).toDouble(),
            width:140,child:IgnorePointer(child:Text(p.label,textAlign:TextAlign.center,
              maxLines:1,overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:SiplyColors.primaryDark))),
          ),
          if(!grouped&&points.length==1)
            Positioned(bottom:14,left:14,right:14,child:Text(points.first.label,textAlign:TextAlign.center,
              style:const TextStyle(color:SiplyColors.primaryDark,fontWeight:FontWeight.w700))),
        ]),
      );
    });
  }
}

class _CoordinateGrid extends CustomPainter {
  const _CoordinateGrid();
  @override void paint(Canvas canvas,Size size){
    final paint=Paint()..color=Colors.white.withOpacity(.65)..strokeWidth=1;
    for(double x=16;x<size.width;x+=32){canvas.drawLine(Offset(x,0),Offset(x,size.height),paint);}
    for(double y=16;y<size.height;y+=32){canvas.drawLine(Offset(0,y),Offset(size.width,y),paint);}
  }
  @override bool shouldRepaint(covariant _CoordinateGrid oldDelegate)=>false;
}

Future<void> openExternal(BuildContext context,Uri uri) async{
  try{
    final ok=await launchUrl(uri,mode:kIsWeb?LaunchMode.platformDefault:LaunchMode.externalApplication);
    if(!ok&&context.mounted)ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content:Text('Could not open the link. Check your connection.')));
  }catch(_){
    if(context.mounted)ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content:Text('Could not open the link.')));
  }
}

class StationPage extends StatelessWidget{
  final Station station;
  const StationPage({super.key,required this.station});
  @override Widget build(BuildContext context)=>PageBody(children:[
    Heading(station.title,subtitle:'${station.area} · UPM Serdang'),
    Surface(color:SiplyColors.blueLight,child:Column(children:[
      const Icon(Icons.water_drop_rounded,size:56,color:SiplyColors.primary),
      const SizedBox(height:9),
      Text(station.statusLabel,textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:6),Text(station.description,textAlign:TextAlign.center),
    ])),
    if(station.hasCoordinates)Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Building coordinates',style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:5),
      Text('${station.latitude!.toStringAsFixed(6)}, ${station.longitude!.toStringAsFixed(6)}'),
      if(station.source!=null)TextButton(onPressed:()=>openExternal(context,Uri.parse(station.source!)),
        child:const Text('Official UPM building information')),
    ])),
    FilledButton.icon(onPressed:()=>openExternal(context,station.mapsUri),
      icon:const Icon(Icons.open_in_new_rounded),label:Text(station.hasCoordinates?'Open building in Google Maps':'Search building in Google Maps')),
    if(station.hasCoordinates)OutlinedButton.icon(
      onPressed:()=>openExternal(context,station.directionsUri!),
      icon:const Icon(Icons.directions_walk_rounded),label:const Text('Walking directions to building')),
    const Text('Opening hours and dispenser access have not been confirmed.',
      style:TextStyle(color:SiplyColors.muted)),
  ]);
}
