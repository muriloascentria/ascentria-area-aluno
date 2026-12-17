-- 17/12/2026: Radar dos Mentorados liberado para todos os sócios (Murilo, Sandra, Carmem, Diego), a Viviane e a Mariane.
CREATE OR REPLACE FUNCTION public.radar_pode()
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select auth.uid() in ('8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3'::uuid,'a29026ae-d252-4456-bb26-eec09ba778c4'::uuid,'e5c2dc7b-bdcb-41a3-bebf-ee416d96fd28'::uuid,
                        '3ac4f0c3-4db3-4f98-b9b8-c021da4db519'::uuid,'8b5e35ad-0e4a-48ca-bca3-ad7fdcfae3cc'::uuid,'b01a4425-1ba8-4703-9c40-3301a0de7249'::uuid)
      or exists(select 1 from profiles where id=auth.uid() and conta_teste and espelho_de in ('a29026ae-d252-4456-bb26-eec09ba778c4'::uuid,'e5c2dc7b-bdcb-41a3-bebf-ee416d96fd28'::uuid,
                        '3ac4f0c3-4db3-4f98-b9b8-c021da4db519'::uuid,'8b5e35ad-0e4a-48ca-bca3-ad7fdcfae3cc'::uuid,'b01a4425-1ba8-4703-9c40-3301a0de7249'::uuid));
$function$;
