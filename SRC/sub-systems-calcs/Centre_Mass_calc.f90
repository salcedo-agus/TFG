subroutine first_stack_center_mass_calculation(Rocket)
    use rocket_types
    implicit none
    type(Rocket_t) Rocket
    integer i, tank_index
    type(Element_t), dimension(Rocket%number_of_stages)   :: Engine           ! the dimension indicates the stage for each element 
    type(Element_t), dimension(Rocket%number_of_stages)   :: Thrust_str
    type(Element_t), dimension(Rocket%number_of_stages)   :: inter_tank_str
    type(Element_t), dimension(Rocket%number_of_stages,2) :: Tank             ! Oxidizer and fuel tanks include insulation
    type(Element_t), dimension(Rocket%number_of_stages)   :: aft_skirt        
                                                            ! 1 = fuel tank | 2 = Oxidizer tank 
    type(Element_t), dimension(Rocket%number_of_stages)   :: Avionics
    type(Element_t), dimension(Rocket%number_of_stages)   :: Inter_stage_str
    type(Element_t), dimension(Rocket%number_of_stages)   :: Unpr_str
    type(Element_t), dimension(Rocket%number_of_stages)   :: Wiring
    type(Element_t), dimension(Rocket%number_of_stages)   :: Fuel 
    type(Element_t), dimension(Rocket%number_of_stages)   :: Oxidizer 
    
    type(Element_t) forward_skirt     ! Only upper stage
    type(Element_t) Payload ! Rocket payload
    
    real(8) X                  ! [m] aux. variable for defining position
    real(8) LP_to_CM_distance  ! [m] Element CM position with LP_position as Datum
    real(8) Frustum_den, Frustum_num ! [m] Thin Cone Frustume auxiliary variables 
    real(8) dome_height, tank_height
    real(8) m_Xcm              ! SUM(mi*X_cmi)
    real(8) Mtot               ! SUM(mi)

    ! This loop defines the elements as point or distributed masses
    do i=1, Rocket%number_of_stages
        Engine(i)%point_mass          = .True.
        Thrust_str(i)%point_mass      = .False.
        Tank(i,1)%point_mass          = .False.
        Tank(i,2)%point_mass          = .False.
        Avionics(i)%point_mass        = .True.
        Inter_stage_str(i)%point_mass = .False.
        Unpr_str(i)%point_mass        = .False.
        Wiring(i)%point_mass          = .False.
        Fuel(i)%point_mass            = .False.
        Oxidizer(i)%point_mass        = .False.
        aft_skirt(i)%point_mass       = .False.  
        inter_tank_str(i)%point_mass  = .False.
    end do
    forward_skirt%point_mass = .False.
    Payload%point_mass = .False.

    ! This loop defines the mass of each element
    do i=1, Rocket%number_of_stages
        Engine(i)%mass          = Rocket%stage(i)%m_engines
        Thrust_str(i)%mass      = Rocket%stage(i)%m_thrust_structure
        Tank(i,1)%mass          = Rocket%stage(i)%tank(1)%m_shell + Rocket%stage(i)%tank(1)%m_insulation
        Tank(i,2)%mass          = Rocket%stage(i)%tank(2)%m_shell + Rocket%stage(i)%tank(2)%m_insulation
        Avionics(i)%mass        = Rocket%stage(i)%m_avionics
        Inter_stage_str(i)%mass = Rocket%stage(i)%m_inter_stage_str
        Unpr_str(i)%mass        = Rocket%stage(i)%m_unpr_str
        Wiring(i)%mass          = Rocket%stage(i)%m_wiring
        Fuel(i)%mass            = Rocket%stage(i)%tank(1)%m_liq
        Oxidizer(i)%mass        = Rocket%stage(i)%tank(2)%m_liq
        aft_skirt(i)%mass       = Rocket%stage(i)%m_aft_skirt
        inter_tank_str(i)%mass  = Rocket%stage(i)%m_inter_tank_str
    end do

    ! For first stage, mass at qmax is used
    Fuel(i)%mass            = Rocket%stage(1)%tank(1)%liquid_mass_qmax
    Oxidizer(i)%mass        = Rocket%stage(1)%tank(2)%liquid_mass_qmax
    !======================================

    forward_skirt%mass = Rocket%m_forward_skirt
    Payload%mass = Rocket%rm_L

    ! This loop defines the position of the lowest point of each sub_systems element
    X = 0.d0 ! Start at the base of the rocket (DATUM)
    do i=1, Rocket%number_of_stages
        Engine(i)%LP_position      = X
        Thrust_str(i)%LP_position  = X
        Wiring(i)%LP_position      = X
        Unpr_str(i)%LP_Position    = X
        aft_skirt(i)%LP_position   = X

        X = X + Rocket%stage(i)%L_aft_skirt     ! aft_skirt_str must be considered

        do tank_index = 1, 2
            Tank(i,tank_index)%LP_position = X 
            if (Rocket%stage(i)%tank(tank_index)%Geometry == 1) then       ! Cylindrical Tank
                dome_height = Rocket%stage(i)%Diameter /(2.d0 * Rocket%stage(i)%tank(tank_index)%dome_AR)
                tank_height = 2.d0*dome_height + Rocket%stage(i)%tank(tank_index)%h_cyl
            else if (Rocket%stage(i)%tank(tank_index)%Geometry == 2) then  ! Spherical Tank
                dome_height = Rocket%stage(i)%Diameter /(2.d0 * Rocket%stage(i)%tank(tank_index)%dome_AR)
                tank_height = 2.d0*dome_height
            else if (Rocket%stage(i)%tank(tank_index)%Geometry == 3) then  ! Toroidal Tank 
                tank_height = 2.d0*Rocket%stage(i)%tank(tank_index)%Circular_section_radius
            else 
                tank_height = 0.d0 ! Avoids "may be unitialized" warning
            end if
            if (tank_index == 1) then
                X = X + tank_height
                inter_tank_str(i)%LP_position = X
                X = X + Rocket%stage(i)%L_inter_tank_str ! Move to the bottom of the next tank
            else 
                X = X + tank_height
            end if
        end do
        Fuel(i)%LP_position     = Tank(i,1)%LP_position 
        Oxidizer(i)%LP_position = Tank(i,2)%LP_position

        Avionics(i)%LP_position        = X
        Inter_stage_str(i)%LP_position = X

        X = X + Rocket%stage(i)%L_inter_stage_str ! Move to start of next stage
    end do

    forward_skirt%LP_position = X
    LP_to_CM_distance = Rocket%L_forward_skirt / 2.d0
    forward_skirt%CM = forward_skirt%LP_position + LP_to_CM_distance
    ! Lowest point of the fairing is the last one to be defined
    X = X + Rocket%L_forward_skirt
    Payload%LP_position = X 
    LP_to_CM_distance = Rocket%stage(Rocket%number_of_stages)%Diameter / 3.d0
    Payload%CM = Payload%LP_position + LP_to_CM_distance

    ! This loop defines the Center Mass of each sub_systems element
    do i=1, Rocket%number_of_stages

        do tank_index = 1, 2
            if (Rocket%stage(i)%tank(tank_index)%Geometry == 1) then       ! Cylindrical Tank
                dome_height = Rocket%stage(i)%Diameter /(2.d0 * Rocket%stage(i)%tank(tank_index)%dome_AR)
                LP_to_CM_distance = dome_height + Rocket%stage(i)%tank(tank_index)%h_cyl/2.d0
            else if (Rocket%stage(i)%tank(tank_index)%Geometry == 2) then  ! Spherical Tank
                dome_height = Rocket%stage(i)%Diameter /(2.d0 * Rocket%stage(i)%tank(tank_index)%dome_AR)
                LP_to_CM_distance = dome_height
            else if (Rocket%stage(i)%tank(tank_index)%Geometry == 3) then  ! Toroidal Tank 
                LP_to_CM_distance = Rocket%stage(i)%tank(tank_index)%Circular_section_radius
            end if 
            tank(i,tank_index)%CM = LP_to_CM_distance + tank(i,tank_index)%LP_Position
        end do

        !******* PROVISIONAL ********
        Fuel(i)%CM     = tank(i,1)%CM
        Oxidizer(i)%CM = tank(i,2)%CM
        !****************************
        LP_to_CM_distance = Rocket%stage(i)%Length/2.d0
        Wiring(i)%CM = Wiring(i)%LP_Position + LP_to_CM_distance
        Unpr_str(i)%CM = Unpr_str(i)%LP_Position + LP_to_CM_distance  

        LP_to_CM_distance = Rocket%stage(i)%L_inter_tank_str / 2.d0
        inter_tank_str(i)%CM = inter_tank_str(i)%LP_position + LP_to_CM_distance
        if (.not. (i == Rocket%number_of_stages)) then
            LP_to_CM_distance = Rocket%stage(i)%Diameter / 3.d0
        else
            LP_to_CM_distance = Rocket%stage(i)%Diameter * 2.d0 / 3.d0
        end if
        Avionics(i)%CM = Avionics(i)%LP_Position + LP_to_CM_distance

        Engine(i)%CM = Engine(i)%LP_Position

        if (i == 1) then
            LP_to_CM_distance = Rocket%stage(i)%Diameter / 4.d0
            Thrust_str(i)%CM = Thrust_str(i)%LP_Position + LP_to_CM_distance
        else 
            Thrust_str(i)%CM = Thrust_str(i)%LP_Position
        end if

        LP_to_CM_distance = Rocket%stage(i)%L_aft_skirt / 2.d0
        aft_skirt(i)%CM = aft_skirt(i)%LP_position + LP_to_CM_distance

        if (.not. (i == Rocket%number_of_stages)) then
            if (abs(Rocket%stage(i)%Diameter - Rocket%stage(i+1)%Diameter) / Rocket%stage(i)%Diameter < 0.05) then
                LP_to_CM_distance = Rocket%stage(i)%L_inter_stage_str / 2.d0
            else
                Frustum_den = (Rocket%stage(i+1)%Diameter + Rocket%stage(i)%Diameter) / 2.d0  
                Frustum_num =  Rocket%stage(i+1)%Diameter + Rocket%stage(i)%Diameter / 2.d0
                LP_to_CM_distance = Rocket%stage(i)%L_inter_stage_str/3.d0 * Frustum_num/Frustum_den 
            end if 
            Inter_stage_str(i)%CM = Inter_stage_str(i)%LP_Position + LP_to_CM_distance
        else 
            Inter_stage_str(i)%CM = Inter_stage_str(i)%LP_Position ! As failsafe, the CM location of stages without 
            !                                                        interstage str is set at the top of the stage
        end if 
    end do

    ! For first stage, liquid CM position at qmax is used
    Fuel(1)%CM     = Fuel(1)%LP_Position + Rocket%stage(1)%tank(1)%liqud_LP_CM_distance
    Oxidizer(1)%CM = Oxidizer(1)%LP_position + Rocket%stage(1)%tank(2)%liqud_LP_CM_distance
    ! ===================================================

    ! This loop calculates the centre of mass of the first stack
    m_Xcm = 0.d0
    Mtot  = 0.d0
    do i=1, Rocket%number_of_stages
        m_Xcm = m_Xcm + Engine(i)%mass         *Engine(1)%CM
        m_Xcm = m_Xcm + Thrust_str(i)%mass     *Thrust_str(i)%CM
        m_Xcm = m_Xcm + Tank(i,1)%mass         *Tank(i,1)%CM 
        m_Xcm = m_Xcm + Tank(i,2)%mass         *Tank(i,2)%CM
        m_Xcm = m_Xcm + Avionics(i)%mass       *Avionics(i)%CM
        m_Xcm = m_Xcm + Inter_stage_str(i)%mass*Inter_stage_str(i)%CM
        m_Xcm = m_Xcm + Unpr_str(i)%mass       *Unpr_str(i)%CM
        m_Xcm = m_Xcm + Wiring(i)%mass         *Wiring(i)%CM
        m_Xcm = m_Xcm + Fuel(i)%mass           *Fuel(i)%CM
        m_Xcm = m_Xcm + Oxidizer(i)%mass       *Oxidizer(i)%CM
        m_Xcm = m_Xcm + aft_skirt(i)%mass      *aft_skirt(i)%CM
        m_Xcm = m_Xcm + inter_tank_str(i)%mass *inter_tank_str(i)%CM
        
        Mtot = Mtot + Engine(i)%mass
        Mtot = Mtot + Thrust_str(i)%mass
        Mtot = Mtot + Tank(i,1)%mass         
        Mtot = Mtot + Tank(i,2)%mass         
        Mtot = Mtot + Avionics(i)%mass       
        Mtot = Mtot + Inter_stage_str(i)%mass
        Mtot = Mtot + Unpr_str(i)%mass       
        Mtot = Mtot + Wiring(i)%mass         
        Mtot = Mtot + Fuel(i)%mass           
        Mtot = Mtot + Oxidizer(i)%mass       
        Mtot = Mtot + aft_skirt(i)%mass      
        Mtot = Mtot + inter_tank_str(i)%mass    
    end do
    m_Xcm = m_Xcm + forward_skirt%mass * forward_skirt%CM
    m_Xcm = m_Xcm + Payload%mass       * Payload%CM

    Mtot = Mtot + forward_skirt%mass
    Mtot = Mtot + Payload%mass

    Rocket%first_stack_CM_qmax = m_Xcm/Mtot
end subroutine