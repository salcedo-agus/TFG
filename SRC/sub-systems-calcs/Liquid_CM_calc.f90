subroutine first_stage_liquid_center_mass_calculation(Rocket, t_maxq)
    use rocket_types
    use kepler_torus
    use constants
    implicit none
    type(Rocket_t) Rocket
    real(8), intent(in) :: t_maxq
    integer tank_index
    real(8) prop_spent                 ! Proppelant spent from liftoff until maxq
    real(8) oxidizer_spent, fuel_spent ! Oxidizer and fuel spent from liftoff until maxq
    real(8) oxidizer_mass, fuel_mass   ! First stage oxidizer and fuel masses at maxq 
    real(8), dimension(2) :: liquid_volume ! Liquid volume in each tank, defined as a vector to use in the loop 
    real(8), dimension(2) :: x_cm_liq ! Distance from tank apex to each liquid CM
    ! Cylindrical Tank variables
    real(8) dome_height, dome_volume, cylinder_volume, total_volume
    real(8) cos_arg, frac ! Auxiliary variables
    real(8) H ! H = Distance from tank apex to liquid surface
    real(8) v ! v = Liquid volume as a fraction of a cylinder of radius R and height h_dome
    real(8) s ! s = Liquid height above lower tangent line
    real(8) U ! U = Empty volume at the top of the tank
    real(8) a ! a = Distance from liquid surface to top dome apex
    real(8) L ! L = Tank length 
    ! Spherical Tank variables
                ! v = Liquid volume as a fraction of the sphere's volume
    real(8) phi ! Auxiliary variable
    real(8) R   ! R = Sphere radius (R=D/2)
    ! Toroidal Tank variables
                ! H 
    real(8) psi ! psi = Central angle of the wetted circular segment 
                ! phi 
    real(8) kappa 
    real(8) Major_Radius ! R = major radius from the torus axis to the centre of the tube
    real(8) err
    integer iter, ierr

    prop_spent = Rocket%stage(1)%m_dot * t_maxq

    fuel_spent = prop_spent * Rocket%stage(1)%f_fuel_oxi/(1.d0 + Rocket%stage(1)%f_fuel_oxi)
    oxidizer_spent = prop_spent * 1.d0/(1.d0 + Rocket%stage(1)%f_fuel_oxi)

    fuel_mass = Rocket%stage(1)%tank(1)%m_liq - fuel_spent
    oxidizer_mass = Rocket%stage(1)%tank(2)%m_liq - oxidizer_spent

    liquid_volume(1) = fuel_mass/Rocket%stage(1)%tank(1)%rho_liq
    liquid_volume(2) = oxidizer_mass/Rocket%stage(1)%tank(2)%rho_liq

    Rocket%stage(1)%tank(1)%liquid_volume_qmax = liquid_volume(1)
    Rocket%stage(1)%tank(2)%liquid_volume_qmax = liquid_volume(2)

    do tank_index=1, 2 ! 1 for fuel, 2 for oxidizer
        if (Rocket%stage(1)%tank(tank_index)%Geometry == 1) then       ! Cylindrical Tank
            dome_height = Rocket%stage(1)%Diameter / (2.d0 * Rocket%stage(1)%tank(tank_index)%dome_AR)
            dome_volume = 1.d0/6.d0 * pi * Rocket%stage(1)%Diameter**2 * dome_height
            cylinder_volume = pi/4.d0 * Rocket%stage(1)%Diameter**2 * Rocket%stage(1)%tank(tank_index)%h_cyl
            total_volume = cylinder_volume + 2.d0 * dome_volume
            if (liquid_volume(tank_index) < dome_volume) then
                v = liquid_volume(tank_index) /(pi/4.d0*Rocket%stage(1)%Diameter**2*dome_height)
                cos_arg = (dacos(1.d0-3.d0/2.d0*v + 4.d0*pi))/3.d0
                H = dome_height * (1.d0 + 2.d0* cos(cos_arg))
                x_cm_liq = H*(8.d0*dome_height - 3.d0*H)/(4.d0 *(3.d0*dome_height - H))
            else if (liquid_volume(tank_index) < dome_volume + cylinder_volume) then
                s = 4.d0*(liquid_volume(tank_index)-dome_volume)/(pi*Rocket%stage(1)%Diameter**2)
                x_cm_liq = (dome_volume*5.d0*dome_height/8.d0 + pi*Rocket%stage(1)%Diameter**2*s &
                    /4.d0*(dome_height+s/2.d0))/liquid_volume(tank_index)
            else if (liquid_volume(tank_index) < 2.d0*dome_volume + cylinder_volume) then 
                U = total_volume - liquid_volume(tank_index)
                v = U/(pi/4.d0*Rocket%stage(1)%Diameter**2*dome_height)
                cos_arg = (dacos(1.d0-3.d0/2.d0*v + 4.d0*pi))/3.d0
                a = dome_height * (1.d0 + 2.d0*cos(cos_arg))
                L = Rocket%stage(1)%tank(tank_index)%h_cyl + 2.d0 * dome_height
                frac = a*(8.d0*dome_height-3.d0*a)/(4.d0*(3*dome_height-a))
                x_cm_liq(tank_index) = (total_volume * L/2.d0 - U*(L - frac))/liquid_volume(tank_index)
            end if 
        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 2) then  ! Spherical Tank
            dome_height = Rocket%stage(1)%Diameter / (2.d0 * Rocket%stage(1)%tank(tank_index)%dome_AR)
            R = Rocket%stage(1)%Diameter/2.d0
            v = liquid_volume(tank_index)/(pi*R**2*dome_height)
            phi = dacos(1.d0-3.d0/2.d0*v)
            H = dome_height*(1.d0 + 2.d0*cos((phi+4.d0*pi)/3.d0))
            x_cm_liq(tank_index) = (H*(8.d0*dome_height-3.d0*H))/(4*(3.d0*dome_height-H))
        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 3) then  ! Toroidal Tank 
            Major_Radius = Rocket%stage(1)%Diameter/2.d0 - Rocket%stage(1)%tank(tank_index)%Circular_section_radius
            kappa = liquid_volume(tank_index)/(2.d0*pi*Rocket%stage(1)%tank(tank_index)%Circular_section_radius**2)
            call newton_psi(kappa, 1.0d-12, psi_guess(kappa), 50, psi, iter, err, ierr)

            phi = 0.5d0*psi
            H   = Rocket%stage(1)%tank(tank_index)%Circular_section_radius*(1.d0 - cos(phi))
            x_cm_liq(tank_index) = Rocket%stage(1)%tank(tank_index)%Circular_section_radius - &
                2.d0*Rocket%stage(1)%tank(tank_index)%Circular_section_radius*sin(phi)**3 / (3.d0*(phi - sin(phi)*cos(phi)))
        end if
    end do

    ! ==== FUNCTIONAL CHECK =============
    do tank_index = 1, 2
        if (Rocket%stage(1)%tank(tank_index)%Geometry == 1) then       ! Cylindrical Tank
            dome_height = Rocket%stage(1)%Diameter / (2.d0 * Rocket%stage(1)%tank(tank_index)%dome_AR)
            if (x_cm_liq(tank_index) < 0.d0) then
                ! Aviso en caso de que el cm del liquido de negativo
                print*, "ERROR:", tank_index, "tank negative CM position"
                x_cm_liq(tank_index) = 0.d0
            else if (x_cm_liq(tank_index) > dome_height + Rocket%stage(1)%tank(tank_index)%h_cyl/2.d0) then
                ! Aviso en caso de que el cm del liquido este por encima de la mitad del tanque (fisicamente imposible)
                print*, "ERROR:", tank_index, "tank CM position higher than expected" 
                x_cm_liq(tank_index) = dome_height + Rocket%stage(1)%tank(tank_index)%h_cyl/2.d0
            end if
        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 2) then  ! Spherical Tank
            dome_height = Rocket%stage(1)%Diameter / (2.d0 * Rocket%stage(1)%tank(tank_index)%dome_AR)
            if (x_cm_liq(tank_index) < 0.d0) then
                ! Aviso en caso de que el cm del liquido de negativo
                print*, "ERROR:", tank_index, "tank negative CM position"
                x_cm_liq(tank_index) = 0.d0
            else if (x_cm_liq(tank_index) > dome_height) then
                ! Aviso en caso de que el cm del liquido este por encima de la mitad del tanque (fisicamente imposible)
                print*, "ERROR:", tank_index, "tank CM position higher than expected" 
                x_cm_liq(tank_index) = dome_height 
            end if
        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 3) then  ! Toroidal Tank
            if (x_cm_liq(tank_index) < 0.d0) then
                ! Aviso en caso de que el cm del liquido de negativo
                print*, "ERROR:", tank_index, "tank negative CM position"
                x_cm_liq(tank_index) = 0.d0
            else if (x_cm_liq(tank_index) > Rocket%stage(1)%tank(tank_index)%Circular_section_radius) then
                ! Aviso en caso de que el cm del liquido este por encima de la mitad del tanque (fisicamente imposible)
                print*, "ERROR:", tank_index, "tank CM position higher than expected" 
                x_cm_liq(tank_index) = Rocket%stage(1)%tank(tank_index)%Circular_section_radius
            end if
        end if
    end do
    ! ===================================

    ! == Liquid CM as Rocket variable ===
    do tank_index=1, 2
        Rocket%stage(1)%tank(tank_index)%liqud_LP_CM_distance = x_cm_liq(tank_index)
    end do
    ! ===================================
end subroutine first_stage_liquid_center_mass_calculation 